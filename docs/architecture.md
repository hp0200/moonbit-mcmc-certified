# M0 架构与数据流

本文档说明 M0 最小闭环的包依赖、数据模型、确定性策略与扩展边界。

## 1. 包依赖

```text
rng        （零内部依赖）
detmath    （零内部依赖）
chain      （仅 core）
kernel     -> rng, detmath, chain
diag       -> chain, detmath
experiment -> chain, detmath, diag, kernel, rng
sandbox    -> chain, diag, experiment, kernel
proof      -> chain, experiment, rng, sandbox（仅 for "test" 桥接测试；主包零运行依赖）
```

设计原则：

- 零外部依赖，仅使用 MoonBit core。
- 依赖方向单向，无循环依赖。
- `kernel` 不依赖 `diag` / `experiment`；`diag` 只依赖只读链数据与确定性数学。
- `sandbox` 仅作为上层接口原型与顺序降级后端，复用既有实验/诊断入口，不改变既有采样、诊断与序列化语义。
- `proof` 仅承载整数骨架规格与固定样例桥接测试，不引入运行时依赖，也不改变既有包的公开语义或序列化格式。
- 根包只保留模块元数据与测试入口，避免与子包冲突。

## 2. 数据模型与布局

`Chains` 存储三维数组 `n_chains × n_steps × n_params`，按链优先、再按步、最后按参数扁平化：

```text
offset(chain, step, param) = (chain * n_steps + step) * n_params + param
```

元数据 `ChainMetadata` 包含：

- `seed : UInt64`
- `model_name : String`
- `kernel_name : String`

`Chains::to_bytes` 的规范二进制布局（全部小端）：

```text
magic "MCMC"            4 bytes
format version          1 byte (0x01)
n_chains, n_steps, n_params   u32 each
seed                    u64
model_name              u32 char count + UTF-32LE code points
kernel_name             u32 char count + UTF-32LE code points
payload                 n_chains*n_steps*n_params * u64 (raw IEEE-754 bits)
```

`Chains::bitwise_equal` 比较维度、元数据以及每个 double 的原始 64 位表示，因此 `-0.0` 与 `+0.0`、不同 NaN payload 均视为不同。`Chains::hash` 对规范序列化字节计算 FNV-1a 64 位指纹。

## 3. 确定性数值与随机策略

### 3.1 RNG（`rng`）

- 状态：4 个 `UInt64` 的 xoshiro256**。
- 种子扩展：SplitMix64（参考常量 `0x9E3779B97F4A7C15` 及混合乘数）。
- 全零状态被替换为固定非零状态，保持公共构造总函数化。
- `uniform_open01` 使用高 53 位生成 `[0, 1)` double。
- `next_below` 使用拒绝采样消除模偏差。
- 每条链的种子在 `kernel` 中通过额外 `splitmix64(seed + γ·(chain_index+1))` 派生，避免相邻链初始状态共享混合输出。

### 3.2 数学（`detmath`）

- `det_exp`：范围约减到 `[-ln2/2, ln2/2]` 后使用 14 项 Taylor 多项式与 2 的幂缩放。
- `det_log`：IEEE-754 位分解提取指数/尾数，归约到 `[sqrt(2)/2, sqrt(2)]` 后用 `atanh` 奇级数。
- `det_sqrt`：位级初值 + 6 次 Newton 迭代。
- `ApproxError` 记录绝对/相对工程误差界。
- `Interval` 提供闭区间外扩算术；`exp`/`log`/`sqrt` 用工程误差界外扩，除零与定义域错误返回 `IntervalError`。

## 4. MCMC 内核

### 4.1 Metropolis-Hastings

- 策略 trait：`ProposalStrategy::propose(Self, FixedArray[Double], Rng) -> FixedArray[Double]`。
- 对称路径（`run_mh`）：接受率使用 `log_alpha = log_target(x') - log_target(x)`；`log_alpha < 0` 时通过 `u < det_exp(log_alpha)` 判定，从而不调用平台 `exp`。参考实现 `RandomWalkProposal` 在 `[-scale, +scale]^dim` 上做独立均匀增量。
- 非对称路径（`AsymmetricProposalStrategy` + `run_mh_asymmetric`）：trait 提供 `propose`、`log_q(from, to)` 与 `validate`；每次提议分别计算 `log_q(current, proposed)` 与 `log_q(proposed, current)`，接受率按 `alpha = min(1, exp(log_target(proposed) - log_target(current) + log_q_reverse - log_q_forward))` 使用 `det_exp` / `det_log` 实现，不调用平台 `libm`。`log_q` 允许 `-infinity`（零密度并拒绝提议），NaN / `+infinity` 返回 `KernelErrorInvalidProposalDensity`；目标对数密度仍允许 `-infinity` 并拒绝 NaN / `+infinity`（`KernelErrorNonFiniteTarget`）；`validate` 为 false 或维度/参数/初始状态非法时返回 `KernelErrorInvalidConfiguration` / `KernelErrorDimensionMismatch` 等错误。种子派生、burn-in、状态有限性检查与链存储与 `run_mh` 一致，`ChainMetadata.kernel_name` 为 `asymmetric-metropolis-hastings`。
- 具体非对称实现：`AsymmetricRandomWalkProposal(dim, left_scale, right_scale)` 每维在 `[-left_scale, +right_scale]` 上均匀增量，解析 `log_q = -dim * det_log(left_scale + right_scale)`（support 内）或 `-infinity`（support 外）；支持 `left_scale != right_scale`，非正/非有限尺度或溢出参数校验失败。当前只覆盖具体非对称提议实现，不代表任意提议下的收敛/遍历性证明。
- 目标对数密度允许 `-infinity`（零密度），拒绝 NaN 与 `+infinity`。

### 4.2 Gibbs

- 策略 trait：`GibbsSampler::sweep(Self, FixedArray[Double], Rng) -> Unit`。
- `run_gibbs_observed` 允许 `observe : state -> observation` 映射，把完整采样状态压缩为诊断参数（如 Ising 的磁化强度与能量）。
- 2D Ising 实现：`IsingGibbs` 采用棋盘格（sublattice parity）逐点更新，周期边界，条件概率 `p(+1) = 1 / (1 + det_exp(-2βh))`。
- 观测：每格点磁化强度与每格点能量；以 2 参数链输出。

## 5. 诊断（`diag`）

- **Split R-hat**：每条链对半切分为 `2·n_chains` 条长度 `floor(n_steps/2)` 的子链，计算链间方差 `B`、链内方差 `W`、`var_hat = ((n-1)/n)W + B/n`，`R-hat = det_sqrt(var_hat / W)`。
- **ESS**：按链均值中心化，计算各链 lag 自协方差并除以该链 lag-0 方差，按链平均；使用 Geyer initial positive sequence 成对求和（`rho_2t + rho_2t+1`），`tau = -1 + 2·sum(pairs)`，`ESS = n_chains·n_steps / max(tau, 1)`。
- **MCSE**：`det_sqrt(var_hat / ESS)`。
- **状态**：`DiagnosticStatus` 枚举表示单个参数与整体可信状态，严重度从低到高为 `Trusted < LowEss < HighRhat < DegenerateVariance < NonFinite < InsufficientSamples`。
- 默认阈值：`R-hat ≤ 1.01` 且 `ESS ≥ 400`；这些是启发式点估计阈值，不是统计收敛证明。
- **区间认证证书（`diagnose_certified`）**：以原始 double 作为点区间，用 `detmath::Interval` 的外扩算术逐步镜像 split R-hat、ESS、MCSE 计算，输出 `r_hat_interval` / `mcse_interval` / `ess_interval`；按既有阈值把包络分类为 `Proven` / `Undecidable` / `Failed`（严重度 `Proven < Undecidable < Failed`），并给出 `CertificateReason` 与原 `DiagnosticStatus` 的映射。
- **ESS 保守路径**：当 Geyer 成对自相关区间跨零、截断点无法唯一确定时，改用保守截断界（对可能包含的 pair 取上界、对确定正前缀取下界）得到 `ess_interval`，标记 `ess_conservative = true` 并在原因码中体现；普通路径使用区间外扩的 tau/ESS，不把单侧下界伪装成双侧区间。`MCSE = sqrt(var_hat / ESS)` 区间由 `var_hat` 与 ESS 区间传播得到，不引入新的 MCSE 通过/失败阈值。
- **证书持久化**：`CertifiedDiagnosticReport::to_bytes` / `from_bytes` 使用 `CERT` magic + 版本 1 的规范小端编码（区间端点保存原始 IEEE-754 位模式），`bitwise_equal` 比较全部字段的位模式，`hash` 对规范字节计算 FNV-1a 64 位指纹。
- **兼容性**：原 `diagnose` / `DiagnosticReport` / `DiagnosticStatus` 的签名、阈值、状态优先级与 golden 哈希保持不变；证书是增量 API，只对工程区间包络作分类，不是统计收敛证明或机器检查证明。

## 6. 端到端实验（`experiment`）

| 实验 | 采样器 | 目标 | 参数 |
| --- | --- | --- | --- |
| 2D Gaussian MH | `RandomWalkProposal(2, 1.1)` | 均值 `(0.5, -1.0)`、单位方差各向同性高斯 | 坐标 `x0, x1` |
| 2D Ising Gibbs | `IsingGibbs(6, 0.3)` | `6×6` 周期边界 Ising，`H = -Σ s_i s_j`，`β = 0.3` | 每格点磁化强度、每格点能量 |

`ExperimentResult` 同时保存链、诊断报告、链哈希与诊断哈希，便于跨后端比较与序列化验证。跨后端 golden 测试还直接通过 `run_mh_asymmetric` 使用 `AsymmetricRandomWalkProposal(2, 1.0, 1.3)`（seed=2028, 8 chains, 4000 steps, burn-in 500）在 2D Gaussian 目标上断言链哈希 `9291129376794550844` 与诊断哈希 `6725679070547777551`（`trusted`）；该基线只覆盖该具体提议与配置，不是任意提议的收敛证明。

### 6.1 混合精度与误差传播实验套件

- 精度模式：`PrecisionMode` 包含 `PrecisionF64`（基线，恒等映射）、`PrecisionSimF32`（尾数保留 24 位有效位）与 `PrecisionSimF16`（尾数保留 11 位有效位）。后两者是纯 MoonBit 整数位操作的确定性软件降低精度模拟：round-to-nearest-even、保留符号与 Double 指数范围，保留 ±0/±Inf，NaN 规范化为单一 quiet NaN；不使用平台 `Float` 运算或 `libm`。
- 量化作用点：2D Gaussian MH 对提议状态与目标对数密度做量化；2D Ising Gibbs 对条件概率 `p_plus` 与记录的磁化强度/能量观测值做量化；`rng` 整数流与每链种子派生不变。基线 `PrecisionF64` 的链哈希/诊断哈希与既有 `run_gaussian_mh` / `run_ising_gibbs` 对齐。
- 记录与证书：`MixedPrecisionRecord` 保存配置元数据（seed、model、kernel、precision、n_chains、n_steps、burn_in、模型参数、接受率口径）、接受率（MH 为 post-burn-in 提议接受比例；Gibbs sweep 固定记 1.0）、链哈希、诊断哈希、`diagnose` 点估计与 `diagnose_certified` 三态证书状态/原因/区间上下界/`ess_conservative`，以及每个参数的 `r_hat` / `ess` / `mcse` 区间覆盖标记（`inside` / `outside` / `unavailable`）。ESS 保守时只检查下界侧。
- 序列化与入口：每条记录序列化为 `MPX1` 规范文本（所有 Double 与哈希按原始 IEEE-754 位模式的十六进制记录），支持 `to_text` / `from_text` 往返、损坏输入拒绝与 FNV-1a `text_hash`；`moon run cmd/main -- experiment` 运行固定 6 配置套件并输出规范文本，`moon run cmd/main` 默认输出保持兼容。
- 边界：降低精度为确定性软件模拟，不是硬件 f16/f32 认证；区间界为工程区间，不是形式化证明；覆盖标记只表达点估计与工程区间包的包含关系，不构成统计收敛证明；混合精度套件未做外部对拍；外部参考对拍由 `parity/` + `tools/` 基于 Python/NumPy/SciPy 固定 fixture 与 ArviZ split R-hat 参考完成；ArviZ bulk ESS/mean MCSE 因估计器不同仅作信息性记录，未做完整系统级对拍。

## 7. 沙箱执行接口原型（`sandbox`）

- 依赖：`sandbox -> chain, diag, experiment, kernel`（通过 `experiment` 复用采样与诊断路径）。
- 类型与策略：`SandboxConfig` 描述模型（当前仅 `Gaussian2DMH`）、维度、精度模式、种子、链参数以及声明式 `SandboxQuota` / `SandboxCapabilities`；`SandboxRequest`、`SandboxResult`、`SandboxFailure`、`SandboxExecutionStatus` 与 `SandboxError` 分别描述请求、结果、失败审计和显式错误。`SandboxBackend` 是开放的策略 trait，预留给后续 Wasm 组件/宿主运行时实现。
- 规范序列化：`SandboxConfig::to_text` / `from_text` 使用 `SBX1` 文本格式，`SandboxAuditLog::to_text` / `from_text` 使用 `AUD1` 文本格式；`hash` 为对规范文本的 FNV-1a 64 位指纹。解析拒绝损坏或不一致输入。
- 顺序降级后端：`InProcessBackend` 校验请求与配置，在 `PrecisionF64` 下直接路由到 `experiment.run_gaussian_mh`，再调用 `diag.diagnose_certified` 生成证书；输出链、诊断报告、证书及哈希与直接调用逐位一致。`sim_f32` / `sim_f16` 当前显式返回 `unsupported_precision`。
- 审计日志：记录请求 ID、后端名、请求摘要、配置哈希、执行状态、链哈希、诊断哈希、证书哈希、证书状态与错误原因（失败路径链/证书哈希为空）；哈希确定性可复算。
- 边界：配额与能力字段仅为声明元数据，后端不强制文件系统/网络/模块限制或资源上限；不启动真实 Wasm 宿主，不提供操作系统级安全隔离；当前只是接口原型与确定性顺序降级后端，后续 Wasm 宿主接入需单独实现并验证。

## 8. 整数骨架形式化验证规格（`proof/`）

- 包配置：`proof/moon.pkg` 设置 `proof_enabled = true`，主包无运行依赖；`for "test"` 依赖 `chain`、`experiment`、`rng`、`sandbox`，仅用于模型与现有实现的一致性桥接测试。现有 `rng` / `chain` / `sandbox` 等运行时公开 API 与序列化格式不变。
- 规格布局：`proof/integer_spec.mbtp` 定义逻辑侧谓词、模型函数与引理；`proof/integer_model.mbt` 定义可执行整数骨架模型及 `where { proof_require / proof_ensure / proof_axiomatized / proof_reasoning }` 契约；`proof/integer_model_test.mbt` 用固定样例桥接现有布局与校验行为。
- 覆盖的不变量：
  - `Chains` 扁平化索引：`chain_offset_logic` 与 `chain_offset_invariant` 要求维度为正、索引在界内，且 `offset == (chain * n_steps + step) * n_params + param`、`0 <= offset < n_chains * n_steps * n_params`；`chain_offset_model` 带 `proof_require` / `proof_ensure` 与局部 `proof_assert`。
  - 序列化长度/维度：`serialized_dimensions_valid_model` 与 `dimensions_positive` 对应三维正整数校验（普通契约，已证明）；`serialized_payload_bytes_model` 与 `serialized_length_valid_model` 因 lowering 不支持 Int32→Int64 转换改为 `proof_axiomatized: true` trusted surface；`serialized_payload_bytes_post` / `serialized_length_invariant` 弱化为维度正性、正长度、8 字节对齐与上界 `<= 17179869176L`，精确的 `n_chains * n_steps * n_params * 8` 乘积等式不在求解器契约内、仅由桥接测试固定样例覆盖；`dimensions_positive_loop_model` 因 lowering 不支持 `FixedArray::from_array` 改为 axiomatized trusted surface。
  - RNG 整数约束：`next_below_pre` / `next_below_post` 记录 `0 < upper_bound` 与 `0 <= result < upper_bound`；`next_below_value_accepted` 弱化为 `(0 < upper_bound) && (value >= 0UL)`（移除不支持的 UInt64 转换/模运算）；`next_below_range_model` 为普通契约（已证明）；`rejection_sample_model` 显式标记 `proof_axiomatized: true` 作为 trusted surface，因为当前证明模型未建模 `UInt64` 模运算/转换与拒绝采样循环。
  - 沙箱配置约束：`sandbox_dimension_valid_model`、`sandbox_quota_valid_model`、`sandbox_config_valid_model` 对应维度 `> 0`、链参数正性、`burn_in >= 0` 与配额字段 `> 0` 的声明式整数部分（不包含能力字符串校验或隔离/配额强制）。
- 证明状态：`moon check --deny-warn` 检查 `.mbtp` 与契约的类型/语法；E4207 lowering 错误已修复（`moon prove proof --output-json` stdout 为空、`.mlw`/`.mi` 正常生成），但本机 Windows 上 `moon` CLI wrapper 在求解器前因 `\\?\` 路径规范化报 `mkdir "\\\\?"` harness anomaly（退出 1、`harness_error`，真实输出见 `docs/proof-output.json`）。直接调用同一 `moonc-prove -emit-only` + `moonc-prove -prove-whyml` 两步（相对路径，`moonc` 内置 Why3 runtime，Z3 5.1.0 在 PATH）退出 0：report `result=success`，`valid=9, invalid=0, timeout=0, oom=0, step_limit=0, unknown=0, failure=0`，9 个已证明目标为 `chain_offset_nonnegative'vc`、`chain_offset_below_total'vc`、`next_below_result_range_lemma'vc`、`chain_offset_model'vc`、`serialized_dimensions_valid_model'vc`、`next_below_range_model'vc`、`sandbox_dimension_valid_model'vc`、`sandbox_quota_valid_model'vc`、`sandbox_config_valid_model'vc`（Why3 session 均为 Z3 5.1.0 `status="valid"`）；无 Z3 的 negative control 为 `failure=39 / no prover available`。Trusted surface 共 4 个（`rejection_sample_model`、`serialized_payload_bytes_model`、`dimensions_positive_loop_model`、`serialized_length_valid_model`）；精确 payload 乘积等式与循环实现未由求解器证明。当前数学整数模型不建模运行时溢出、IEEE-754 浮点、区间包含、统计诊断或沙箱隔离/配额强制；模型函数与现有实现之间仅由固定样例测试桥接，不构成精化证明。

## 9. M1+ 扩展路线（规划，未实现）

- 形式化验证推进：规避/修复 `moon prove` 在 Windows 上的 `\\?\` harness 异常；逐步消除 4 个 `proof_axiomatized` trusted surface（恢复精确 payload 乘积等式、循环模型与 UInt64 建模），并扩展机器整数溢出建模；当前已有 9 个整数骨架 VC 由 Z3 5.1.0 经直接 `moonc-prove -prove-whyml` 证明，真实输出保存在 `docs/proof-output.json`。
- 诊断增强：rank-normalized split-R-hat、Pareto-smoothed IS、与 Stan/ArviZ 的对照测试与覆盖保证研究。
- 采样器扩展：自适应 MH、HMC/NUTS、并行回火、离散模型与分层模型；更多非对称提议族与理论分析仍属后续扩展。
- 平台与工具链：Linux/macOS native 的 bit-exact 验证矩阵、更多 MoonBit 版本兼容测试。
- Wasm / Agent 沙箱：真实 Wasm 组件/宿主运行时、操作系统级隔离、强制资源配额与权限策略执行（当前仅有接口原型与顺序降级后端）。
