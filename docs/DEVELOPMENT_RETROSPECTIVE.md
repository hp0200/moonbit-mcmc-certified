# 开发复盘与 AI 工具角色（Development Retrospective）

本文档复盘 `moonbit-mcmc-certified` 从 M0 基线到 `0.2.2`（含 `0.2.0` 基线、`0.2.1` 编译器兼容补丁与 `0.2.2` 发布包同步）的开发过程，集中记录项目背景、关键架构决策、AI 辅助开发流程、人工审查与实跑验证方式、开源参考边界及已知限制。

本文档只做技术复盘，不新增能力声明。当前可复核的边界与命令见 [verification-boundary.md](verification-boundary.md)，12 月计划逐项证据见 [ACCEPTANCE_EVIDENCE.md](ACCEPTANCE_EVIDENCE.md)，架构细节见 [architecture.md](architecture.md)。

## 1. 项目背景与 MoonBit 生态缺口

`moonbit-mcmc-certified` 的目标是回答：在有限精度浮点与多个执行目标（`wasm`、`wasm-gc`、`js`、`native`）下，MCMC 链、收敛诊断与统计量何时可以被稳定复现、审阅和比较。

项目启动时关注的 MoonBit 生态缺口主要有四类：

1. **跨后端逐位可复现的随机流缺失。** 随机数、状态序列化与链序列化若依赖平台随机源、平台数学库或非规范文本格式，同一种子在 `wasm`、`wasm-gc`、`js`、`native` 之间可能产生不同位模式，难以建立可比较的 golden 基线。
2. **确定性数值原语与误差意识不足。** 采样核和诊断若直接调用平台 `libm` 的 `exp` / `log` / `sqrt`，会把宿主数学库差异带入链结果；仅返回布尔可信状态也缺少可审计的区间与原因分类。
3. **诊断结果缺少结构化失败分类与规范化序列化。** 点估计阈值标签不足以区分样本不足、退化方差、非有限值、链间偏移与低 ESS；诊断报告与证书需要确定性编码、哈希与逐位比较，才能跨后端回归。
4. **可复现基线与可信边界分散。** 随机模拟基础设施需要同时给出已测试行为、未证明假设和外部参考对拍范围，避免把工程误差界、启发式阈值或固定样例测试误写成机器检查证明。

因此，项目定位为 MoonBit 随机模拟与诊断基础设施的增量补充，而不是通用数学库或完整 MCMC 平台替代品。设计上保持零外部依赖、单向包依赖、跨后端确定性，并显式区分“已证明 / 已测试 / 未覆盖”。

## 2. 关键架构决策

### 2.1 零外部依赖与单向包依赖

- `moon.mod` 不引入 registry 外部依赖，运行时只使用 MoonBit core；各包通过本地路径单向依赖。
- 依赖关系保持为：`rng` / `detmath` 为底层，`chain` 只依赖 core，`kernel -> rng, detmath, chain`，`diag -> chain, detmath`，`experiment -> chain, detmath, diag, kernel, rng`；`sandbox`、`parity`、`proof` 与 `tools/parity_check` 位于上层或开发工具层。
- 这样做的收益是缩小构建面、降低跨后端差异来源、便于审计许可证和依赖边界；代价是确定性数学、诊断与工具链需要在本仓库自行实现。
- 相关文件：`moon.mod`、各包 `moon.pkg`、[architecture.md](architecture.md) 第 1 节。

### 2.2 确定性 RNG 与每链种子派生

- `rng` 实现 xoshiro256**，使用 4 个 `UInt64` 状态；种子扩展使用 SplitMix64 及公开参考常量（如 `0x9E3779B97F4A7C15` 及相关混合乘数）。
- 全零状态在公开构造路径中被替换为固定非零状态；`uniform_open01` 使用高 53 位生成 `[0, 1)`；`next_below` 使用拒绝采样消除模偏差。
- 状态序列化为 32 字节小端格式，`Rng::from_bytes` 拒绝错误长度与全零状态；`state_hash` 与 `output_hash` 使用 FNV-1a 64 位指纹。
- `kernel` 中每条链的种子通过额外 SplitMix64 混合派生，避免相邻链共享同一初始状态混合输出。
- 约束：这是确定性、非密码学 PRNG，不用于安全敏感场景；设计未做密码学分析。
- 相关文件：`rng/rng.mbt`、`rng/rng_test.mbt`、`kernel/kernel.mbt`、`kernel/asymmetric.mbt`。

### 2.3 `detmath` 不调用平台 `libm`

- `det_exp` 做范围约减后使用 Taylor 多项式与 2 的幂缩放；`det_log` 用 IEEE-754 位分解后做 `atanh` 奇级数；`det_sqrt` 使用位级初值与 Newton 迭代。
- `detmath` 仅使用基本浮点运算、整数位操作与确定性迭代，不调用平台 `libm`；这使 `exp` / `log` / `sqrt` 的位级行为在不同后端上可比较。
- `ApproxError` 记录绝对/相对工程误差界；`Interval` 提供闭区间外扩算术，`exp` / `log` / `sqrt` 基于工程误差界与 `next_up` / `next_down` 外扩，除零与定义域错误返回 `IntervalErrorDivisionByZero` / `IntervalErrorDomain`。
- 这些函数是确定性近似而非正确舍入实现；误差界与区间是工程界，不是机器检查证明。
- 相关文件：`detmath/detmath.mbt`、`detmath/detmath_test.mbt`。

### 2.4 规范二进制序列化、`MCMC` magic 与 `bitwise_equal`

- `Chains` 存储 `n_chains × n_steps × n_params` 三维数组，按链优先、步次之、参数最后扁平化：`offset = (chain * n_steps + step) * n_params + param`。
- `Chains::to_bytes` 使用版本 1 的规范小端布局：4 字节 `MCMC` magic、1 字节版本、三个 `u32` 维度、`u64` seed、`model_name` 与 `kernel_name` 的 `u32` 字符数 + UTF-32LE 码点，以及按原始 IEEE-754 位模式保存的 `u64` 负载。
- `Chains::from_bytes` 拒绝错误 magic、未知版本、截断、尾随字节、非法维度与非法 UTF-32 码点；`Chains::hash` 对规范序列化字节计算 FNV-1a 64 位指纹。
- `Chains::bitwise_equal` 比较维度、元数据以及每个 double 的原始 64 位模式，因此 `-0.0` 与 `+0.0`、不同 NaN payload 均视为不同；这避免了普通浮点相等比较掩盖位级差异。
- 相关文件：`chain/chain.mbt`、`chain/chain_test.mbt`。

### 2.5 结构化诊断：split R-hat、Geyer ESS 与 MCSE

- `diag.diagnose` 计算每个参数的 split R-hat、基于 Geyer initial positive sequence 的 ESS 与 `MCSE = sqrt(var_hat / ESS)`。
- 每条链对半切分为 `2 × n_chains` 条子链；计算链间方差、链内方差、`var_hat`，再用 `det_sqrt` 得到 R-hat；ESS 使用链均值中心化后的 pooled autocorrelation 与成对 lag 自相关求和。
- 默认启发式阈值为 R-hat ≤ `1.01` 且 ESS ≥ `400.0`；`DiagnosticStatus` 覆盖 `trusted`、`low_ess`、`high_rhat`、`degenerate_variance`、`non_finite`、`insufficient_samples` 等结构化状态，并保留确定性哈希与逐位比较。
- 关键决策是把点估计接口与后加的区间证书接口分开：`diagnose` / `DiagnosticReport` 保持签名、阈值、状态优先级与既有 golden 哈希不变；三态证书作为增量 API。
- 边界：R-hat / ESS / MCSE 是有限样本点估计与启发式标签，不构成“链已收敛”的统计证明。
- 相关文件：`diag/diag.mbt`、`diag/diag_test.mbt`。

### 2.6 三态区间证书与保守 ESS

- `diagnose_certified` 以原始 double 作为点区间，使用 `detmath::Interval` 的外扩算术逐步传播 split R-hat、ESS 与 MCSE，输出 `r_hat_interval`、`ess_interval`、`mcse_interval` 及每参数证书。
- 三态分类保持既有阈值：`Proven` 要求 R-hat 区间上界 ≤ `1.01` 且 ESS 区间下界 ≥ `400.0`；`Failed` 覆盖区间反驳或输入无效/退化/样本不足/非有限值；`Undecidable` 覆盖区间跨阈值、无法建立有效包络或区间错误。
- ESS 在 Geyer pair 区间跨零、截断点不唯一时，改用保守截断界计算 `ess_interval`，并显式设置 `ess_conservative = true` 与对应原因码；不把单侧保守下界伪装成双侧区间。MCSE 区间由 `var_hat` 区间与 ESS 区间传播得到，不引入新的 MCSE 阈值。
- 证书支持 `CERT` v1 规范序列化、原始位模式保存、`bitwise_equal` 与 FNV-1a 哈希；IID 链与交替 ±1 保守 ESS 链分别有固定 golden 哈希，跨后端断言一致。
- 边界：证书是工程区间传播，不是机器检查的统计或数值证明；`Proven` 不代表统计收敛，`Failed` 不是假设检验结论，`Undecidable` 也不代表发散。
- 相关文件：`diag/certificate.mbt`、`diag/certificate_test.mbt`、`diag/certificate_wbtest.mbt`、`detmath/detmath.mbt`。

### 2.7 非对称提议 MH

- `AsymmetricProposalStrategy` 提供 `propose`、`log_q(from, to)` 与 `validate`；`run_mh_asymmetric` 每次提议分别计算前向与反向后验提议对数密度，按 `alpha = min(1, exp(log_target(proposed) - log_target(current) + log_q_reverse - log_q_forward))` 接受或拒绝。
- 指数与对数路径使用 `detmath::det_exp` / `detmath::det_log`，不调用平台 `libm`；`log_q` 允许 `-infinity`（零密度并拒绝提议），NaN / `+infinity` 返回 `KernelErrorInvalidProposalDensity`；目标对数密度允许 `-infinity` 并拒绝 NaN / `+infinity`。
- 具体实现 `AsymmetricRandomWalkProposal(dim, left_scale, right_scale)` 支持 `left_scale != right_scale`，每维在 `[-left_scale, +right_scale]` 上均匀增量，解析 `log_q` 在 support 内为常数、support 外为 `-infinity`，并校验非正/非有限参数。
- 固定配置（2D Gaussian、`AsymmetricRandomWalkProposal(2, 1.0, 1.3)`、seed=2028、8 chains、4000 steps、burn-in 500）纳入跨后端 golden 回归；原 `run_mh`、`ProposalStrategy`、`RandomWalkProposal`、`GibbsSampler`、`run_gibbs(_observed)` 保持兼容。
- 边界：覆盖具体非对称均匀随机游走实现与固定配置，不代表任意提议下的收敛/遍历性证明。
- 相关文件：`kernel/asymmetric.mbt`、`kernel/asymmetric_test.mbt`、`kernel/asymmetric_wbtest.mbt`、`experiment/experiment_test.mbt`。

### 2.8 混合精度与误差传播软件模拟

- `PrecisionMode` 包含 `f64` 基线、`sim_f32`（尾数保留 24 位有效位）与 `sim_f16`（尾数保留 11 位有效位）；后两者使用纯 MoonBit 整数位操作对 Double 的表示做确定性舍入模拟，round-to-nearest-even，保留符号与 Double 指数范围，保留 ±0/±Inf，NaN 规范化为单一 quiet NaN，不依赖平台 `Float` 运算或 `libm`。
- 量化作用点固定在 Gaussian MH 的提议状态与目标对数密度、Ising Gibbs 的条件概率与观测值；`rng` 整数流与每链种子派生规则不变。
- `MixedPrecisionRecord` 记录配置元数据、接受率、链/诊断哈希、点估计、三态证书状态/原因/区间上下界、`ess_conservative` 与每参数区间覆盖标记（`inside` / `outside` / `unavailable`）；每条记录使用 `MPX1` 规范文本与 FNV-1a 哈希，支持往返与损坏输入拒绝。
- 固定 6 配置套件（2D Gaussian MH 与 2D Ising Gibbs × `f64` / `sim_f32` / `sim_f16`）通过 `moon run cmd/main -- experiment` 输出，基线 `f64` 与既有实验哈希一致，精度变化可在哈希/统计量中观测。
- 边界：低精度模式是确定性软件模拟，不是硬件 f16/f32 认证；区间界来自工程区间传播，覆盖标记不代表统计收敛或外部参考实现误差认证。
- 相关文件：`experiment/mixed_precision.mbt`、`experiment/mixed_precision_test.mbt`、`cmd/main/main.mbt`、`bench/main.mbt`。

### 2.9 `parity` 固定 fixture 外部参考对拍

- `tools/gen_reference.py` 以 Python 标准库为必需路径，运行时检测 NumPy / SciPy / ArviZ 并在 fixture 中显式记录版本与后端；初始 fixture 生成时 ArviZ 未安装，后续验收补强阶段通过 `python -m pip install arviz` 安装 1.4.0；当前实际环境为 Python 3.12.0、NumPy 2.5.4、SciPy 1.18.1、ArviZ 1.4.0，`reference_backends=stdlib,numpy,scipy,arviz`、`diagnostics_backends=stdlib,numpy,arviz`。
- fixture 覆盖固定 SplitMix64 / xoshiro256** 输入与哈希、`uniform_open01` / `next_below(17)`、20 组 `det_exp` / `det_log` / `det_sqrt` 输入（Python math / NumPy / SciPy 参考）、11 个 detmath 特殊值归类，以及 5 个 Chains fixture 的规范字节/链哈希与 R-hat / ESS / MCSE 参考值；主 fixture 另含 ArviZ 1.4.0 `rhat(method="split")` 参考，ArviZ bulk ESS/mean MCSE 作信息性记录。
- MoonBit 侧精确比较（整数、哈希、规范链字节、位模式、特殊值分类）与容差比较（数学近似、统计量）分离；容差写入 fixture 与文档，比较式固定为 `abs(actual-reference) <= abs_tol + rel_tol * abs(reference)`。
- 测试只读取已提交的嵌入快照 `parity/reference_fixture_data_test.mbt`，不启动 Python 子进程，因此 `wasm-gc` / `js` 也能运行测试；CLI `tools/parity_check` 读取 `tools/reference_fixture.json`，并在缺失 fixture 时显式返回 `skipped` / `dependency_missing`。
- `tools/parity_check/moon.pkg` 设置 `supported_targets = "+native+wasm"`，该 CLI 只支持 `native` / `wasm` 目标。
- 实际评估结果：`moon run tools/parity_check -- tools/reference_fixture.json` 输出 `status=passed`、`exact=73/73`、`tolerance=74/74`、`failures=0`，最大绝对误差 `4.440892098500626e-16`、最大相对误差 `1.2985370998879047e-13`。
- 边界：SciPy 1.18.1 实际用于 detmath 参考（`scipy.special.expm1`、`scipy.special.xlogy`、`scipy.linalg.sqrtm`），ArviZ 1.4.0 实际用于 split R-hat 参考；ArviZ bulk ESS/mean MCSE 与项目 Geyer ESS/MCSE 估计器定义不同，仅作信息性记录，不冒充等价公式；当前只覆盖固定 fixture，不是 Stan / ArviZ / coda / MCMCChains.jl 等系统级对拍，也不是机器检查证明。
- 相关文件：`tools/gen_reference.py`、`tools/reference_fixture.json`、`tools/parity_check/main.mbt`、`tools/parity_check/moon.pkg`、`parity/parity.mbt`、`parity/parity_test.mbt`、`parity/reference_fixture_data_test.mbt`。

### 2.10 `sandbox` 接口原型

- `sandbox` 定义 `SandboxConfig`、`SandboxQuota`、`SandboxCapabilities`、`SandboxRequest`、`SandboxResult`、`SandboxAuditLog`、`SandboxFailure` 与显式 `SandboxError`；配置与审计日志分别使用 `SBX1` / `AUD1` 规范文本与 FNV-1a 哈希，解析拒绝损坏或不一致输入。
- `SandboxBackend` 是开放的策略 trait，预留给后续 Wasm 组件/宿主运行时实现；`InProcessBackend` 是确定性顺序降级后端，将 `Gaussian2DMH` + `PrecisionF64` 路由到 `experiment.run_gaussian_mh`，再调用 `diag.diagnose_certified` 生成证书，输出与直接调用逐位一致。
- `sim_f32` / `sim_f16` 在原型后端显式返回 `unsupported_precision`；缺失后端、非法配置/维度/精度/请求与内核错误均显式返回错误，不静默产生 NaN。
- 边界：配额与能力字段只是声明元数据，不强制文件系统/网络/模块限制或资源上限；不启动真实 Wasm 宿主，不提供操作系统级安全隔离；审计日志是确定性文本与指纹，不含认证加密或签名。
- 相关文件：`sandbox/types.mbt`、`sandbox/backend.mbt`、`sandbox/serialize.mbt`、`sandbox/sandbox_test.mbt`。

### 2.11 `proof` 整数骨架与显式 trusted surface

- `proof/moon.pkg` 启用 `proof_enabled = true`；`proof/integer_spec.mbtp` 定义逻辑谓词、模型函数与引理，`proof/integer_model.mbt` 提供带 `proof_require` / `proof_ensure` / `proof_assert` / `proof_invariant` / `proof_axiomatized` / `proof_reasoning` 契约的可执行整数模型。
- 覆盖的整数不变量包括：`Chains` 扁平化索引的维度正性/索引界/偏移边界；序列化维度与 payload 长度约束；`next_below` 的 `upper_bound > 0` 与结果范围；`SandboxConfig` 维度/链参数/配额正向约束。3 个桥接测试把固定样例与现有 `chain` / `rng` / `sandbox` 行为对齐。
- E4207 lowering 错误已修复：为 `serialized_payload_bytes_model`、`dimensions_positive_loop_model`、`serialized_length_valid_model` 添加 `proof_axiomatized: true` + `proof_reasoning`（lowering 不支持 Int32→Int64 转换与 `FixedArray::from_array`），并把 `serialized_payload_bytes_post`、`serialized_length_invariant`、`next_below_value_accepted` 弱化为 lowering 可接受的谓词；修复后 `moon prove proof --output-json` 不再产生任何 E4207（stdout 为空），`.mlw`/`.mi` 正常生成。
- 真实证明结果（Z3 5.1.0，`moonc` 内置 Why3 runtime）：本机 Windows 上 `moon` CLI wrapper 在调用求解器前因把路径规范化为 `\\?\` 报 harness anomaly `mkdir "\\\\?"`（退出 1、`harness_error`）；直接调用同一 `moonc-prove -emit-only` + `moonc-prove -prove-whyml` 两步（相对路径、Z3 在 PATH）退出 0，report `valid=9, invalid=0, timeout=0, oom=0, step_limit=0, unknown=0, failure=0`，Why3 session 记录 9 个目标由 Z3 5.1.0 关闭；缺少 Z3 的 negative control 为 `failure=39` / `no prover available`。全部命令、退出码与输出保存在 `docs/proof-output.json`。
- Trusted surface（`proof_axiomatized: true`，共 4 个，不伪装为已证明）：`rejection_sample_model`（UInt64 模运算/转换与拒绝采样循环语义）、`serialized_payload_bytes_model`、`serialized_length_valid_model`、`dimensions_positive_loop_model`；精确 payload 乘积等式与循环实现仅由固定样例桥接测试覆盖。当前整数模型使用数学整数，不建模运行时溢出、IEEE-754 浮点、区间包含、统计诊断或沙箱隔离/配额强制，模型与运行时实现仅由固定样例桥接，不构成精化证明。
- 相关文件：`proof/integer_spec.mbtp`、`proof/integer_model.mbt`、`proof/integer_model_test.mbt`、`proof/moon.pkg`、`docs/proof-output.json`。

### 2.12 跨后端 golden、CI 矩阵与基准边界

- `experiment` 的 2D Gaussian MH、2D Ising Gibbs 与非对称 MH 固定配置，`diag` 的证书固定配置，以及混合精度 6 配置套件均在测试中硬编码链/诊断/证书哈希，并在 `wasm`、`wasm-gc`、`js`、`native` 四后端基线中验证一致。
- `.github/workflows/stable_check.yml` 配置 `ubuntu-latest`、`macos-latest`、`windows-latest` × 四后端矩阵；GitHub Actions `stable-check` 已在当前主线实际运行成功（历史验证基线提交 `50d29c1`，v0.2.2 发布前最新 main 验证运行 `51953398876`）。Windows 本机 native 与 `scripts/verify.ps1` 保留手动复现命令。
- `bench/` 复用混合精度 6 配置套件，额外记录 `env.now()` 墙钟耗时。计时受机器、后端、编译选项、缓存与负载影响，只作参考样本，不写入单元测试断言，也不代表生产性能或统计收敛保证。
- 相关文件：`.github/workflows/stable_check.yml`、`scripts/env.ps1`、`scripts/verify.ps1`、`bench/main.mbt`、[BENCHMARK.md](BENCHMARK.md)。

## 3. AI 工具角色、人工审查与实跑验证

### 3.1 AI 工具参与阶段

AI 编程助手在以下阶段提供辅助，但不替代架构决策、外部工具执行与人工验收：

| 阶段 | AI 工具辅助内容 | 人工控制点 |
| --- | --- | --- |
| 需求拆分 | 阅读现有实现与边界文档，把新增需求拆成增量 API、测试与文档项 | 维护者确认目标、非目标、兼容性约束和不修改 CI 的要求 |
| 代码草拟 | 起草确定性 RNG / detmath、链序列化、诊断/证书、非对称 MH、混合精度、sandbox、proof 骨架与命令行入口的实现和测试 | 人工审查公式、位级布局、错误路径、依赖方向及是否调用平台 `libm` / 随机源；检查 `.mbti` 公开接口差异 |
| 测试与文档 | 生成固定样例、golden 哈希测试、规范文本/二进制往返测试、README/边界文档与证据映射草稿 | 以真实命令输出、退出码、哈希和 CI 结果核对文档；对未运行的 native、SMT 证明或外部工具不写成已通过 |
| 外部对拍 | 编写 `tools/gen_reference.py`、fixture 解析与差异报告；安装 ArviZ 并记录 Python/NumPy/SciPy/ArviZ 实际可用性 | 由实际 Python 环境运行生成 fixture；SciPy/ArviZ 用于已实现的参考路径，估计器不同时仅作信息性记录，不手填结果 |
| 形式化规格 | 草拟 `.mbtp` 谓词/引理、`proof_*` 契约、循环 `proof_invariant` 与 trusted surface 标注；修复 E4207 lowering 错误并运行 Z3 5.1.0 证明 | 只报告实际求解器输出：直接 `moonc-prove -prove-whyml` 的 `valid=9 / unknown=0 / invalid=0 / failure=0`、negative control 与 4 个 trusted surface；记录 `moon prove` 的 Windows harness 异常，不伪造证明 |
| 审计与修订 | 对文档、测试计数、边界口径、过时措辞与仓库卫生做只读检查，列出缺口与最小修复范围 | 维护者确认范围与风险；文档修订不修改业务代码、既有测试断言、公开 API、chain 格式、golden 哈希或 CI 配置 |
| 仓库操作 | 通过受控工具运行 `moon fmt` / `moon check` / `moon test`、`git` 状态检查与标签同步 | 推送、分支清理、创建 PR 需在明确指令下执行；不自动合并 PR，不执行 `moon publish` |

### 3.2 人工审查与实跑验证

- 每个增量改动按“实现 + 测试 + 文档 + 边界”成组审阅；公开 API 语义、`chain` 规范格式、既有 golden 哈希与 `.github/workflows/stable_check.yml` 属于受保护约束。
- 实际运行验证包括：`moon fmt --check`、`moon check --deny-warn`、`moon test --deny-warn` 与 `wasm` / `wasm-gc` / `js` / `native` 后端测试；`moon run cmd/main`、`moon run cmd/main -- experiment`、`moon run tools/parity_check -- tools/reference_fixture.json`；以及 `bench/` 参考计时命令。
- 本机 Windows x64 + MSVC 环境的 native 测试与 `pwsh -File .\scripts\verify.ps1` 需人工激活环境后执行并记录；CI 结果以 GitHub Actions 实际运行记录核验。本轮文档补充未重新伪造 native 运行结果，native 与 `verify.ps1` 命令继续保留给维护者手动复验。
- 外部对拍由实际 Python 环境生成 fixture，再由 MoonBit 测试读取嵌入快照或 CLI 读取 JSON；MoonBit 测试运行时不启动 Python 子进程。
- 证明相关结论只采信实际求解器输出：E4207 修复后，`moon prove proof --output-json` 在 Windows 上因 harness `mkdir "\\\\?"` 路径异常失败（lowering 已成功、无 4207）；直接 `moonc-prove -emit-only` + `moonc-prove -prove-whyml` 用 Z3 5.1.0 得到 `valid=9 / invalid=0 / unknown=0 / failure=0`，negative control 无 Z3 时 `failure=39 / no prover available`；`moon check` 结果仍只用于规格类型/语法检查。

### 3.3 未采信或未伪造的结论

开发与审计过程中明确不采信、也不写入文档的结论包括：

- 不把 `moon check` 通过写成 `moon prove` 已证明；只声称实际由 Z3 5.1.0 经 `moonc-prove -prove-whyml` 证明的 9 个 VC，4 个 `proof_axiomatized: true` trusted surface（`rejection_sample_model`、`serialized_payload_bytes_model`、`dimensions_positive_loop_model`、`serialized_length_valid_model`）不声称已证明。
- 不把工程区间证书写成机器检查的 IEEE-754 舍入证明或统计收敛证明；`Proven` / `Undecidable` / `Failed` 只表示区间包络与既有阈值的分类。
- 不把 Python/NumPy/SciPy 固定 fixture 与 ArviZ split R-hat 参考写成 Stan / ArviZ / coda / MCMCChains.jl 系统级对拍；ArviZ bulk ESS/mean MCSE 与项目估计器定义不同，仅作信息性记录，不伪造结果。
- 不把 `sandbox` 接口原型写成真实 Wasm 宿主、操作系统隔离或配额/权限强制；审计日志不是签名或安全边界证明。
- 不把 `sim_f32` / `sim_f16` 软件模拟写成硬件 f16/f32 认证；不把 benchmark 墙钟耗时写成生产性能承诺或测试断言。
- 不把 `wasm` / `wasm-gc` / `js` / `native` 的已测矩阵外推为任意编译器、硬件或所有输入域的证明；xoshiro256** 明确为非密码学 PRNG。

## 4. 开源参考与 Apache-2.0 合规

本项目是 MoonBit 生态中的原创实现，不是对现有 MCMC 平台或参考库的代码移植。运行时只依赖 MoonBit core，不引入第三方源码或外部运行时包；`tools/gen_reference.py` 是开发期外部对拍脚本，不随 MoonBit 包作为运行时依赖分发。

| 参考对象 | 参考点 | 本项目实际使用与边界 | 代码移植 |
| --- | --- | --- | --- |
| Stan | split R-hat / ESS / MCSE 等诊断概念与“采样器—诊断分层”思路 | 仅参考公开统计概念与分层做法；未实现 HMC/NUTS，不复制 Stan 代码或接口 | 否 |
| PyMC | 采样、模型与诊断模块分层及 API 组织方式 | 仅作为模块边界与可读性参考；不引入 PyMC 依赖，不移植其实现 | 否 |
| ArviZ | MCMC 数据结构与诊断报告组织方式 | 安装 ArviZ 1.4.0，用于主 fixture 的 split R-hat 参考（`method="split"`）；bulk ESS/mean MCSE 仅作信息性记录；无代码移植，仍待系统级对拍 | 否 |
| coda | 经典 MCMC 诊断（R-hat、ESS 等）约定 | 参考诊断术语与有限样本阈值思路；不复制 R 代码或结果 | 否 |
| MCMCChains.jl | 链容器、参数维度与诊断结果组织 | 参考链/诊断数据分层；本仓库使用自有 `Chains` 规范格式，不复制 Julia 代码 | 否 |
| SciPy | Python 生态数值参考环境 | 安装 SciPy 1.18.1，用于 detmath 参考（`scipy.special.expm1`、`scipy.special.xlogy`、`scipy.linalg.sqrtm`）；无代码移植 | 否 |
| NumPy | Python 参考数组运算与独立诊断参考 | 作为 `tools/gen_reference.py` 的可选开发依赖，用于生成固定 fixture 的参考数值；不随包分发，不复制源码 | 否 |
| MoonBit core | 语言标准库与工具链 | 通过 `moon.mod` / `moon.pkg` 正常使用 core API；不修改或复制 core 源码，不引入 registry 外部依赖 | 否 |

合规说明：

- 本项目许可证为 Apache License 2.0，见根目录 `LICENSE`；`moon.mod` 中声明 `license = "Apache-2.0"`。
- 项目源码、测试、fixture 与文档为原创编写；外部系统只作为公开算法、接口分层或验证环境参考，未复制其源代码、测试数据或受版权保护的文档段落。
- Python/NumPy/SciPy/ArviZ 等外部工具由开发者在本地单独安装与运行，不被 vendoring 到本仓库；引用其名称仅用于说明参考对象与兼容边界，不表示其对本项目的背书。

## 5. 已知限制与后续方向

### 5.1 已知限制

- 形式化证明仅限 `proof/` 整数骨架中由 lowering 生成的 9 个 VC：已由 Z3 5.1.0 经 `moonc-prove -prove-whyml`（内置 Why3 runtime）证明通过（`valid=9`、`unknown=0`、`invalid=0`、`failure=0`，真实输出见 `docs/proof-output.json`）；本机 Windows 上 `moon prove proof --output-json` CLI wrapper 仍因 `\\?\` 路径规范化报 `harness_error`（E4207 已修复）；4 个 `proof_axiomatized: true` trusted surface（`rejection_sample_model`、`serialized_payload_bytes_model`、`dimensions_positive_loop_model`、`serialized_length_valid_model`）与精确 payload 乘积等式未由求解器证明，仅由固定样例桥接测试覆盖。
- 区间证书与 `detmath` 误差界是工程区间/工程界，不是 IEEE-754 舍入证明或统计收敛证明；R-hat / ESS / MCSE 仍是有限样本点估计与启发式分类。
- 外部对拍仍仅覆盖固定 fixture（Python/NumPy/SciPy detmath 参考与 ArviZ split R-hat 参考；ArviZ bulk ESS/mean MCSE 仅信息性），尚未与 Stan / ArviZ / coda / MCMCChains.jl 做完整系统对拍。
- 采样器仅覆盖对称/非对称随机游走 MH 与 Gibbs 接口；自适应 MH、HMC/NUTS、并行回火、slice sampling 未实现；非对称 MH 仅覆盖具体非对称均匀提议。
- 混合精度低精度模式是软件模拟，不是硬件 f16/f32 认证；基准计时只作参考。
- `sandbox` 仅为接口原型与确定性顺序降级后端，不含真实 Wasm 宿主、操作系统级隔离、资源配额/权限强制或认证审计。
- `wasm` / `wasm-gc` / `js` / `native` 的 bit-exact 结论来自已测环境与 golden 回归，不是对任意编译器、FMA 策略或硬件平台的证明；xoshiro256** 非密码学安全。
- `tools/parity_check` 仅支持 `native` / `wasm` 目标；`moon prove` 需外部 SMT solver（`moonc` 内置 Why3 runtime，已安装 Z3 5.1.0；E4207 lowering 已修复，但 Windows 上 `moon` CLI wrapper 仍因 `\\?\` 路径规范化报 `harness_error`，需要使用直接 `moonc-prove -emit-only` + `-prove-whyml` 两步复现 9 个已证明目标）。

### 5.2 后续方向

- 规避/修复 `moon prove` 在 Windows 上对 `\\?\` 扩展长度路径的 harness 异常，使单一 `moon prove proof --output-json` 命令也能重现 9 个已证明目标；逐步消除 4 个 `proof_axiomatized` trusted surface（恢复精确 payload 乘积等式、循环模型与 UInt64 建模），并扩展机器整数溢出建模。
- 在现有 SciPy/NumPy detmath 与 ArviZ split R-hat 固定 fixture 参考基础上，进一步比较 ArviZ ESS/MCSE 估计器并逐步扩展到 Stan / coda / MCMCChains.jl 等系统级参考；继续保持不伪造未运行的结果。
- 增强诊断（rank-normalized split-R-hat、Pareto-smoothed IS、divergence 类检查）与采样器族（自适应 MH、HMC/NUTS、并行回火等），并继续显式记录理论边界。
- 为 `sandbox` 接入真实 Wasm 组件/宿主运行时，实现可验证的资源配额、文件系统/网络权限策略与操作系统级隔离；在此之前维持“接口原型”定位。
- 扩展跨平台 native / 编译器版本的 bit-exact 验证矩阵，继续用 golden 哈希与 CI 发现工具链差异；保持文档、证据映射与验证边界同步更新。
