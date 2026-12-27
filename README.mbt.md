# moonbit-mcmc-certified

[![CI](https://github.com/hp0200/moonbit-mcmc-certified/actions/workflows/stable_check.yml/badge.svg)](https://github.com/hp0200/moonbit-mcmc-certified/actions/workflows/stable_check.yml)
[![mooncakes](https://img.shields.io/badge/mooncakes-v0.2.2-green)](https://mooncakes.io/docs/#/hp0200/moonbit-mcmc-certified)

`hp0200/moonbit-mcmc-certified` · `v0.2.2` · `Apache-2.0`

**基于 MoonBit 的跨后端 bit-exact MCMC 采样与诊断基础设施**。当前版本 `0.2.2`（M0 研究原型）。

> 项目名中的 `certified` 代表验证纪律与研究目标，而不是对当前能力的超额声明。M0 已实现、已测试与未证明的边界见 [docs/verification-boundary.md](docs/verification-boundary.md)。

## 📚 文档导航

- [docs/architecture.md](docs/architecture.md)：包依赖、数据模型、确定性策略与扩展边界。
- [docs/verification-boundary.md](docs/verification-boundary.md)：已证明 / 已测试 / 未覆盖边界与复现命令。
- [docs/ACCEPTANCE_EVIDENCE.md](docs/ACCEPTANCE_EVIDENCE.md)：12 月计划 7 项到文件、测试、命令与实测结果的证据映射。
- [docs/DEVELOPMENT_RETROSPECTIVE.md](docs/DEVELOPMENT_RETROSPECTIVE.md)：开发复盘、关键架构决策、AI 工具角色与开源参考边界。
- [docs/BENCHMARK.md](docs/BENCHMARK.md)：跨后端性能基准参考结果。
- [docs/RELEASE_NOTES.md](docs/RELEASE_NOTES.md)：v0.2.2 发布说明。
- [CHANGELOG.md](CHANGELOG.md)：版本变更记录。

## 🚀 快速开始

### 环境要求

- MoonBit `0.1.20261218`（`moonc v1.0.0-rc3+59b6157b9`；满足官方 `moonc >= 1.0.0-rc3` 要求）。
- 零外部依赖，仅使用 MoonBit core。
- Windows 的 `native` 后端需要 MSVC Build Tools 与 Windows SDK；仓库提供 `scripts/env.ps1` 自动定位并激活 MSVC 环境。`wasm`、`wasm-gc`、`js` 后端不需要 C 编译器。

### 安装

在已有 MoonBit 模块中作为依赖添加（版本与 mooncakes 最新发布一致）：

```powershell
moon add hp0200/moonbit-mcmc-certified@0.2.2
```

也可以直接使用本仓库源码运行下方示例与测试。

### 运行端到端演示

```powershell
# 在当前 PowerShell 会话激活 MSVC（仅 Windows native 后端需要）
. .\scripts\env.ps1

# 运行 2D Gaussian MH 与 2D Ising Gibbs 端到端演示
moon run cmd/main
```

当前仓库的确定性演示输出（四后端 golden 哈希配置）：

```text
gaussian-2d: trusted=true status=trusted chain_hash=9033267802878035295 diagnostic_hash=7566172569417617052
ising-2d: trusted=true status=trusted chain_hash=212066465830092346 diagnostic_hash=5110848853310869545
```

### 最小公开 API 示例

示例所在包的 `moon.pkg` 需要声明以下依赖：

```text
import {
  "hp0200/moonbit-mcmc-certified/chain",
  "hp0200/moonbit-mcmc-certified/diag",
  "hp0200/moonbit-mcmc-certified/kernel",
}
```

下面示例直接运行 1D 标准正态目标的 8 链随机游走 MH，生成诊断报告，并通过规范化二进制序列化与 `bitwise_equal` 验证链恢复：

```moonbit nocheck
///|
fn main {
  let log_target = fn(state : FixedArray[Double]) -> Double {
    let x = state[0]
    -0.5 * x * x
  }
  let result = @kernel.run_mh(
    @kernel.RandomWalkProposal::new(1, 1.0),
    log_target,
    1,
    FixedArray::from_array([0.0]),
    8, // n_chains
    2000, // n_steps
    300, // burn_in
    2026UL, // seed
    "normal-1d",
  )
  match result {
    Ok(chains) => {
      let report = @diag.diagnose(chains)
      let status = report.overall_status()
      let restored = @chain.Chains::from_bytes(chains.to_bytes()).unwrap()
      println(
        "status=\{status.label()} trusted=\{status.is_trusted()} r_hat=\{report.r_hat(0)} ess=\{report.ess(0)} mcse=\{report.mcse(0)} bit_exact=\{chains.bitwise_equal(restored)} chain_hash=\{chains.hash()}",
      )
    }
    Err(_) =>
      println("sampling failed: invalid configuration or non-finite target")
  }
}
```

### 关键返回类型与错误处理

- 采样入口 `run_mh`、`run_gibbs`、`run_gibbs_observed` 返回 `Result[@chain.Chains, @kernel.KernelError]`；`KernelError` 包含 `KernelErrorInvalidConfiguration`、`KernelErrorDimensionMismatch`、`KernelErrorNonFiniteTarget`、`KernelErrorNonFiniteProposal`、`KernelErrorInvalidObservation`、`KernelErrorInvalidProposalDensity`。
- 端到端入口 `run_gaussian_mh`、`run_ising_gibbs` 返回 `Result[ExperimentResult, @kernel.KernelError]`；`ExperimentResult` 提供 `chains()`、`report()`、`chain_hash()`、`diagnostic_hash()`、`is_trusted()`。
- `Chains::new`、`Chains::zeros`、`Chains::from_bytes` 与 `Rng::from_bytes` 返回 `Option`；非法维度、长度不匹配、损坏或全零状态返回 `None`。
- `@detmath.Interval::div`、`log`、`sqrt` 返回 `Result[Interval, IntervalError]`，错误为 `IntervalErrorDivisionByZero` 或 `IntervalErrorDomain`。
- `DiagnosticReport` 提供 `overall_status()`、`status(param)`、`r_hat(param)`、`ess(param)`、`mcse(param)`、`bitwise_equal` 与 `hash`。`DiagnosticStatus` 的实际枚举值为 `DiagnosticTrusted`、`DiagnosticLowEss`、`DiagnosticHighRhat`、`DiagnosticDegenerateVariance`、`DiagnosticNonFinite`、`DiagnosticInsufficientSamples`，对应标签 `trusted`、`low_ess`、`high_rhat`、`degenerate_variance`、`non_finite`、`insufficient_samples`。
- `is_trusted()` 只是 `overall_status() == DiagnosticTrusted` 的便捷判断，表示在启发式阈值下未触发红旗，不是统计证书。
- `diagnose_certified(Chains) -> CertifiedDiagnosticReport` 基于 `detmath::Interval` 外扩传播 split R-hat、ESS 与 MCSE 的区间上下界，返回每参数的 `ParameterCertificate` 与整体三态证书 `CertificateStatus`（`Proven` / `Undecidable` / `Failed`）、`CertificateReason`、`underlying_status`（映射原 `diagnose` 的 `DiagnosticStatus`）；原 `diagnose` 与 `DiagnosticReport` 保持完全兼容。
- `Proven` 要求 R-hat 区间上界 ≤ `1.01` 且 ESS 区间下界 ≥ `400.0`；`Failed` 覆盖 R-hat 区间下界 > `1.01`、ESS 区间上界 < `400.0` 及非有限值/样本不足/退化方差；`Undecidable` 覆盖区间跨阈值与无法建立有效包络。ESS 在 Geyer pair 区间跨零时使用保守截断界并标记 `ess_conservative = true`，MCSE 区间使用 `var_hat` 与 ESS 区间传播，不设新的 MCSE 阈值。
- 证书提供规范 `to_bytes` / `from_bytes`（`CERT` 版本 1）、`bitwise_equal` 与 FNV-1a 64 位 `hash`；区间证书是工程区间传播，不是机器检查证明，也不是统计收敛证明。

```moonbit nocheck
///|
fn inspect_certificate(chains : @chain.Chains) -> Unit {
  let report = @diag.diagnose_certified(chains)
  println(report.overall_status().label())
  let cert = report.parameter(0)
  println(cert.reason().label())
  println(cert.ess_conservative())
  match cert.r_hat_interval() {
    Some(interval) => println("rhat=[\{interval.lo}, \{interval.hi}]")
    None => println("rhat interval unavailable")
  }
}
```

## ✨ 项目简介

`moonbit-mcmc-certified` 是面向有限精度多后端执行的**跨后端 bit-exact MCMC 采样与诊断基础设施**，目标是回答：在有限精度浮点与多种执行目标下，MCMC 链、收敛诊断与统计量何时可信？

### 目标场景

- 统计物理随机模拟（如 2D Ising 模型）。
- 多链 MCMC 收敛诊断与 Monte Carlo 标准误差估计。
- 可复现随机计算与跨后端 golden 基线。
- Wasm 优先的确定性数值库与后续沙箱化执行基础。

### MoonBit 生态缺口与互补

- 缺少跨后端逐位可复现的随机流、状态序列化与链序列化约定，难以比较不同后端的同一种子结果。
- 采样核容易直接依赖平台随机源或平台 `libm`，在 wasm、wasm-gc、js、native 之间引入数值差异。
- 收敛诊断常退化为布尔值或单一经验阈值，缺少结构化失败分类与可哈希诊断报告。
- 确定性数值库开始具备误差/区间意识，而随机模拟侧缺少可复现基线与明确的可信边界。

本项目补齐 MoonBit 随机模拟与诊断基础设施的这一空白，与现有数值/代数生态互补；定位不是替代 Stan、PyMC、ArviZ 或 Turing.jl，也不重复实现通用数学库。

### 当前版本（0.2.2，M0 研究原型）

M0 已覆盖：确定性 RNG、确定性数学原语与工程误差区间、链数据模型与规范序列化、对称/非对称随机游走 MH 与 Gibbs 接口、结构化 R-hat/ESS/MCSE 诊断、区间认证诊断与三态证书（工程区间传播）、2D Gaussian 与 2D Ising 端到端实验、混合精度与误差传播实验套件、Python/NumPy/SciPy 固定 fixture 参考对拍、ArviZ split R-hat 参考与差异报告、最小 Wasm/Agent 沙箱执行接口原型与确定性顺序降级后端、整数骨架 `.mbtp` 规格与验证边界工件（通过 `moon check` 类型/语法检查；E4207 lowering 错误已修复，直接 `moonc-prove -prove-whyml` + Z3 5.1.0 证明 9 个 VC，report `valid=9` / `unknown=0` / `failure=0`；Windows 上 `moon prove` CLI wrapper 因 `\\?\` 路径规范化报 `harness_error`，输出见 `docs/proof-output.json`），以及跨后端 golden 哈希验证。它**不是**完整的“已认证”统计库，不含形式化证明或 Stan/ArviZ 等完整参考实现系统对拍；区间认证证书是工程区间传播，不是机器检查证明或统计收敛证明；非对称 MH 覆盖具体实现与固定配置，不代表任意提议下的收敛/遍历性证明；降低精度为确定性软件模拟，不是硬件 f16/f32 认证；外部对拍为参考实现验证，不是机器检查证明；沙箱原型仅验证接口、审计日志与顺序降级路径，不宣称操作系统级隔离、真实 Wasm 宿主或配额/权限强制；整数骨架 `.mbtp` 中 9 个可 lowering 验证条件已由 Z3 5.1.0 经直接 `moonc-prove -prove-whyml` 证明（Windows 上 `moon prove` CLI wrapper 当前因 `\\?\` 路径规范化为 harness 异常；E4207 已消除），另有 4 个 `proof_axiomatized: true` trusted surface（`rejection_sample_model`、`serialized_payload_bytes_model`、`dimensions_positive_loop_model`、`serialized_length_valid_model`），精确 payload 乘积等式仅由桥接测试覆盖。

## 📁 项目结构

| 路径 | 职责 |
| --- | --- |
| `moon.mod` | 模块元数据：名称、版本、仓库地址、Apache-2.0、关键词与 `preferred_target = "wasm"` |
| `moon.pkg`、`moonbit-mcmc-certified*.mbt` | 根包元数据导出（`version()`、`project_name()`）与烟雾测试入口 |
| `rng/` | xoshiro256** + SplitMix64 确定性随机源、状态序列化/恢复、FNV-1a 指纹与测试 |
| `detmath/` | 不调用平台 `libm` 的 `det_exp`/`det_log`/`det_sqrt`、`ApproxError`、`Interval` 外扩算术与测试 |
| `chain/` | `Chains`、`ChainMetadata`、扁平化布局、规范二进制序列化、`bitwise_equal`、链哈希与测试 |
| `kernel/` | `ProposalStrategy`/`RandomWalkProposal`/`run_mh`、`AsymmetricProposalStrategy`/`AsymmetricRandomWalkProposal`/`run_mh_asymmetric`、`GibbsSampler`/`run_gibbs(_observed)`、`KernelError` 与测试 |
| `diag/` | split R-hat、Geyer initial positive sequence ESS、MCSE、`DiagnosticReport`、`DiagnosticStatus`、区间认证 `CertifiedDiagnosticReport` / 三态证书与测试 |
| `experiment/` | 2D Gaussian MH、2D Ising checkerboard Gibbs、`ExperimentResult`、混合精度与误差传播实验套件、golden 哈希与测试 |
| `cmd/main/` | 最小可执行演示入口，`moon run cmd/main`；`moon run cmd/main -- experiment` 运行混合精度实验套件 |
| `bench/` | 跨后端混合精度性能基准入口，复用 `experiment` 固定 6 配置套件，输出链/诊断哈希、接受率、证书状态与墙钟耗时 |
| `parity/` | Python 参考 fixture 解析与差异报告：精确/容差比较、缺失 fixture 显式 skipped、损坏输入拒绝与测试 |
| `sandbox/` | 最小 Wasm/Agent 沙箱执行接口原型：配置/能力/配额声明、请求/结果、审计日志、显式错误、可替换 `SandboxBackend` 与确定性顺序降级后端及测试 |
| `proof/` | 整数骨架形式化规格：`.mbtp` 谓词/引理、带 `proof_*` 契约的整数模型、3 个桥接测试；`moon check` 通过；9 个可 lowering VC 由 Z3 5.1.0 经直接 `moonc-prove -prove-whyml` 证明（`valid=9`、`unknown=0`、`failure=0`），Windows 上 `moon prove` CLI wrapper 报 harness anomaly，4 个 trusted surface；真实输出见 `docs/proof-output.json` |
| `tools/` | `gen_reference.py` Python 参考生成器、`reference_fixture.json` 样本 fixture、`parity_check/` MoonBit 对拍 CLI |
| `scripts/env.ps1` | 自动探测并激活 Visual Studio/MSVC 开发者环境，验证 `cl.exe` |
| `scripts/verify.ps1` | 运行 `moon fmt --check`、`moon check --deny-warn` 与四后端测试矩阵 |
| `docs/` | `architecture.md`（包依赖与数据流）、`verification-boundary.md`（已验证/未覆盖边界）、`DEVELOPMENT_RETROSPECTIVE.md`（开发复盘与架构决策）、`ACCEPTANCE_EVIDENCE.md`（12 月计划证据映射）、`BENCHMARK.md`（性能基准参考结果）、`RELEASE_NOTES.md`（v0.2.2 发布说明） |
| `.github/workflows/stable_check.yml` | 3 个 OS × 4 个后端的跨后端验证工作流 |
| `README.md`、`README.mbt.md`、`LICENSE` | 项目说明（两份 README 同步）、Apache License 2.0 |

## 📦 当前已实现功能

**跨后端 bit-exact 确定性随机源（`rng`）**

- `Rng` 基于 xoshiro256**，`Rng::from_seed` 使用 SplitMix64 扩展 64 位种子；全零状态通过 `Rng::from_state` 替换为固定非零状态。
- 提供 `next_u64`、`next_u32`、`uniform_open01`（高 53 位生成 `[0, 1)`）、拒绝采样的无偏 `next_below`。
- `Rng::to_bytes` 输出 32 字节小端规范状态，`Rng::from_bytes` 拒绝错误长度与全零状态；`clone` 复制当前状态。
- `state_hash()` 与 `output_hash(count)` 使用 FNV-1a 64 位指纹；固定种子输出与哈希跨 wasm、wasm-gc、js、native 一致。
- 测试覆盖 SplitMix64 参考向量、xoshiro256** 固定种子流、序列化/恢复/克隆、非法状态拒绝、有界/均匀采样复现与状态推进。

**确定性数值内核（`detmath`）**

- `det_exp`：范围约减到 `[-ln2/2, ln2/2]`，使用 14 项 Taylor 多项式与 2 的幂缩放；`det_log`：IEEE-754 位分解后对 `[sqrt(2)/2, sqrt(2)]` 使用奇级数；`det_sqrt`：位级初值与 6 次 Newton 迭代。
- 仅使用 IEEE-754 基本运算、整数位操作、多项式/级数与 Newton 迭代，不调用平台 `libm`；实现 `det_abs`、`det_is_nan`、`det_is_finite`、`det_is_infinite`、`next_up`、`next_down`。
- `ApproxError::new(absolute, relative)` 描述工程误差界，`contains(reference, approximation)` 判定 `|ref - approx| <= absolute + relative * |ref|`；`exp_error_bound`、`log_error_bound`、`sqrt_error_bound` 分别返回 `(1e-15, 1e-13)`、`(1e-14, 1e-13)`、`(0, 1e-14)` 量级的工程界。
- `Interval` 为闭区间，`new` 自动整理端点；`add`/`sub`/`mul`/`div` 通过 `next_down`/`next_up` 外扩；`exp`/`log`/`sqrt` 基于上述工程误差界外扩，非法定义域返回 `IntervalErrorDomain`，除数区间含零返回 `IntervalErrorDivisionByZero`。
- 这些函数是确定性近似，不是正确舍入实现；测试中的误差界与区间包络是工程界，不是机器检查证明。

**链数据模型（`chain`）**

- `Chains` 将 `n_chains × n_steps × n_params` 按链优先、步次之、参数最后的顺序扁平化：`offset = (chain * n_steps + step) * n_params + param`；提供 `get`、`set`、`series`、`to_data`、`n_samples`。
- `ChainMetadata` 保存 `seed`、`model_name`、`kernel_name`；`Chains::new` 与 `zeros` 对非正维度、长度不匹配或超出 `Int32` 容量返回 `None`。
- `Chains::to_bytes` 生成版本 1 的规范小端格式：4 字节 `MCMC` magic、1 字节版本、三个 `u32` 维度、`u64` seed、UTF-32LE 编码的模型/内核名称，以及按原始 IEEE-754 位模式存储的 `u64` 负载。
- `Chains::from_bytes` 拒绝错误 magic、未知版本、截断、尾随字节、非法维度与非法 UTF-32 码点。
- `Chains::bitwise_equal` 比较维度、元数据和每个 double 的原始 64 位模式，严格区分 `-0.0`/`+0.0` 与不同 NaN payload；`Chains::hash` 对规范序列化字节计算 FNV-1a 64 位指纹。

**最小 MCMC 采样核（`kernel`）**

- `ProposalStrategy` 提供 `propose(Self, FixedArray[Double], @rng.Rng) -> FixedArray[Double]`；`RandomWalkProposal(dim, scale)` 在 `[-scale, +scale]^dim` 上生成独立均匀增量。
- `run_mh` 实现对称随机游走 Metropolis-Hastings；目标对数密度允许 `-infinity`（零密度），拒绝 NaN 与 `+infinity`；支持 burn-in、维度校验与有限性检查。每条链种子由 `splitmix64(seed + 0x9E3779B97F4A7C15 * (chain_index + 1))` 派生。
- `GibbsSampler::sweep` 原地更新完整状态；`run_gibbs_observed` 通过 observer 将完整采样状态映射为诊断参数向量，`run_gibbs` 记录完整状态；内核仅依赖 `rng`、`detmath`、`chain`，不触碰平台随机源或平台数学函数。
- `AsymmetricProposalStrategy` 提供 `propose`、`log_q(from, to)` 与 `validate`；`run_mh_asymmetric` 显式计算前向/反向提议对数密度比，接受率按 `alpha = min(1, exp(log_target(proposed) - log_target(current) + log_q_reverse - log_q_forward))` 用 `@detmath.det_exp` / `@detmath.det_log` 实现，不调用平台 `libm`。目标对数密度允许 `-infinity`（零密度），拒绝 NaN / `+infinity`（`KernelErrorNonFiniteTarget`）；提议对数密度允许 `-infinity`（零密度并拒绝提议），NaN / `+infinity` 返回 `KernelErrorInvalidProposalDensity`；维度、初始状态、参数与提议配置错误返回对应 `KernelError`。
- `AsymmetricRandomWalkProposal(dim, left_scale, right_scale)` 提供可解析密度的具体非对称提议：每维在 `[-left_scale, +right_scale]` 上均匀增量，`log_q = -dim * det_log(left_scale + right_scale)`（support 内）或 `-infinity`（support 外），支持 `left_scale != right_scale`；非正/非有限尺度返回 `KernelErrorInvalidConfiguration`。现有 `run_mh`、`ProposalStrategy`、`RandomWalkProposal`、`GibbsSampler`、`run_gibbs(_observed)` 保持完全兼容。
- 边界说明：当前只覆盖具体非对称提议实现（非对称均匀随机游走），不代表任意提议下的收敛/遍历性证明；非对称 MH 的正确性来自测试与 golden 哈希，不构成统计收敛证明。

**结构化诊断（`diag`）**

- `diagnose(Chains) -> DiagnosticReport` 计算每个参数的 split Gelman-Rubin R-hat、基于 Geyer initial positive sequence 的 ESS 与 MCSE（`sqrt(var_hat / ESS)`）。
- 每条链对半切分为 `2 × n_chains` 条子链计算 R-hat；ESS 使用链均值中心化的 pooled autocorrelation，并以成对 lag 自相关和截断；至少需要 2 条链且每条链至少 4 步，否则返回 `DiagnosticInsufficientSamples` 且指标为 NaN。
- 默认启发式阈值：R-hat ≤ `1.01`、ESS ≥ `400.0`；`DiagnosticStatus` 枚举包含 `DiagnosticTrusted`、`DiagnosticLowEss`、`DiagnosticHighRhat`、`DiagnosticDegenerateVariance`、`DiagnosticNonFinite`、`DiagnosticInsufficientSamples`，整体状态取所有参数中最严重者。
- `DiagnosticReport` 保存维度、阈值、每个参数的 `r_hat`/`ess`/`mcse`/`status`，并提供 `bitwise_equal` 与确定性 `hash`；测试覆盖 IID 可信、链间偏移、常数链、低 ESS、样本不足、非有限值与报告哈希。
- R-hat、ESS、MCSE 是有限样本点估计与启发式标签，不构成“链已收敛”的统计证明。
- `DiagnosticReport` 的点估计与启发式状态保持不变；`CertifiedDiagnosticReport` 的三态证书仅分类区间包络与既有阈值的关系，`Proven` 不代表统计收敛证明，`Failed` 不是假设检验结论，`Undecidable` 也不代表发散。

**端到端实验（`experiment`）**

- 2D Gaussian MH：`run_gaussian_mh(seed, n_chains, n_steps, burn_in)` 使用 `RandomWalkProposal(2, 1.1)` 采样均值 `(0.5, -1.0)`、单位方差各向同性高斯，初始状态 `(0.0, 0.0)`，并返回 `ExperimentResult`。
- 2D Ising Gibbs：`run_ising_gibbs(seed, n_chains, n_steps, burn_in, size, beta)` 使用 `IsingGibbs` 在 `size × size` 周期边界网格上做棋盘格 Gibbs 更新，哈密顿量 `H = -Σ s_i s_j`（单位耦合）；`ising_observables` 输出每格点磁化强度与能量。
- 非法 `size < 2`、非有限或负 `beta` 返回 `KernelErrorInvalidConfiguration`；实验测试验证物理范围（磁化强度 `[-1, 1]`、能量 `[-2, 2]`）、序列化往返、诊断一致性与四后端 golden 哈希。
- 非对称 MH 跨后端 golden 测试：`AsymmetricRandomWalkProposal(2, 1.0, 1.3)`、seed=2028、8 chains、4000 steps、burn-in 500 在 2D Gaussian 目标上断言固定链哈希与诊断哈希；代表具体实现与固定配置的回归基线，不是任意非对称提议的收敛证明。
- **混合精度与误差传播实验套件**：新增 `PrecisionMode`（`f64` / `sim_f32` / `sim_f16`）、`MixedPrecisionConfig`、`MixedPrecisionRecord` 与 `run_mixed_precision_record` / `run_mixed_precision_suite`；覆盖 2D Gaussian MH 与 2D Ising Gibbs，入口为 `moon run cmd/main -- experiment`。
- `PrecisionSimF32` / `PrecisionSimF16` 是纯 MoonBit 整数位操作实现的确定性软件降低精度模拟：将 double 尾数舍入到 24/11 位有效位（round-to-nearest-even，保留符号与 Double 指数范围，保留 ±0/±Inf，NaN 规范化为单一 quiet NaN），不依赖平台 `Float` 或 `libm`；量化作用于 Gaussian MH 的提议状态与目标对数密度、Ising Gibbs 的条件概率 `p_plus` 与观测值，RNG 整数流不变。
- 每条记录稳定序列化为 `MPX1` 规范文本（seed/model/kernel/precision/n_chains/n_steps/burn_in/模型参数/接受率口径/接受率/链哈希/诊断哈希/三态证书状态与原因/每参数点估计、区间上下界、`ess_conservative` 与 `r_hat/ess/mcse` 区间覆盖标记），支持 `to_text` / `from_text` 往返、损坏输入拒绝与 FNV-1a `text_hash`。
- 边界说明：降低精度为确定性软件模拟，不是硬件 f16/f32 认证；区间界为工程区间，不是形式化证明；覆盖率只表达点估计与区间包的工程包含关系，ESS 保守时只检查下界侧；外部参考对拍见下节 `parity` / `tools`。

**参考实现对拍（`parity` / `tools`）**

- `tools/gen_reference.py` 生成 `tools/reference_fixture.json`，并同步生成测试用嵌入快照 `parity/reference_fixture_data_test.mbt`（供无文件系统的 wasm-gc / js 测试读取；CLI 仍直接读取 JSON fixture），记录 Python/NumPy/SciPy/ArviZ 版本、实际命令、后端与说明；本机实际生成环境为 Python 3.12.0、NumPy 2.5.4、SciPy 1.18.1、ArviZ 1.4.0（通过 pip 安装），`reference_backends=stdlib,numpy,scipy,arviz`，`diagnostics_backends=stdlib,numpy,arviz`。
- 参考内容覆盖：SplitMix64 / xoshiro256** 固定 seed 输出与哈希、`uniform_open01` / `next_below` 确定性输出、`det_exp` / `det_log` / `det_sqrt` 与 Python `math` / NumPy / SciPy（`scipy.special.expm1`、`scipy.special.xlogy`、`scipy.linalg.sqrtm`）容差对拍、固定 Chains 输入（多参数、常数、样本不足、非有限、±0）的规范字节/链哈希精确对拍以及 R-hat / ESS / MCSE 参考值；另用 ArviZ 1.4.0 的 `arviz.rhat(..., method="split")` 生成主 fixture 的 split R-hat 参考，并记录 ArviZ `ess(method="bulk")` / `mcse(method="mean")` 信息性参考（估计器定义与项目 Geyer ESS/MCSE 不同）。
- 容差写入 fixture：`det_exp` abs `1e-15` / rel `1e-12`，`det_log` abs `1e-14` / rel `1e-12`，`det_sqrt` abs `1e-15` / rel `1e-12`（基于 `ApproxError` 工程界加少量余量）；诊断量 abs `1e-12` / rel `1e-9`（基于 `det_sqrt` 工程界与不同求和顺序/独立 NumPy/Python 参考实现的保守跨实现容差，不是形式化误差界）；ArviZ split R-hat 使用该诊断容差，ArviZ bulk ESS/mean MCSE 因估计器定义不同只作信息性记录。
- `parity` 包将精确比较（整数、哈希、规范链字节、位模式、特殊值分类）与容差比较（detmath/统计量）分离，输出通过/失败项、最大绝对/相对误差；缺失 fixture 显式 `skipped` / `dependency_missing`，损坏或不支持版本返回 `invalid`，不伪装通过。MoonBit 测试只读取已提交的 fixture 快照（`reference_fixture_data_test.mbt`），不启动 Python 子进程，三后端可直接运行；`tools/parity_check` CLI 读取 `tools/reference_fixture.json`。
- 对拍 CLI：`moon run tools/parity_check -- tools/reference_fixture.json`；本次真实 fixture 评估结果 `status=passed`，`exact=73/73`，`tolerance=74/74`，`max_abs_error=4.440892098500626e-16`，`max_rel_error=1.2985370998879047e-13`，`failures=0`；缺失 fixture 返回 `status=skipped`。
- 目标限制：`tools/parity_check/moon.pkg` 设置 `supported_targets = "+native+wasm"`，因此 `tools/parity_check` CLI 仅支持 `native` / `wasm` 目标（默认 `wasm` 可直接运行，Windows native 需先激活 MSVC）；`wasm-gc` / `js` 仅运行读取嵌入快照的 `parity` 包测试。
- 边界：外部对拍为参考实现验证，不是机器检查证明；当前仅覆盖固定 fixture 与指定输入范围；SciPy 用于 detmath 参考，ArviZ 1.4.0 用于 split R-hat 参考；ArviZ bulk ESS/mean MCSE 与项目 Geyer ESS/MCSE 估计器定义不同，只作信息性记录；无伪造外部结果。

**沙箱执行接口原型（`sandbox/`）**

- `SandboxConfig` 保存模型（当前仅 `Gaussian2DMH`）、维度、精度模式、种子、链参数、`SandboxQuota` 与 `SandboxCapabilities`；能力/配额字段仅作声明并进入配置哈希，当前后端不强制资源上限、文件系统/网络或模块限制。
- `SandboxRequest` / `SandboxResult` / `SandboxAuditLog` 与显式 `SandboxError` / `SandboxFailure` 描述请求、结果和失败审计；审计日志记录请求摘要、配置哈希、执行状态、链哈希、诊断哈希、证书哈希、证书状态与错误原因，`AUD1` 规范文本与 FNV-1a 哈希可确定性复算。
- 配置使用 `SBX1` 规范文本序列化/解析往返并拒绝损坏输入；`SandboxBackend` 为开放 trait，`execute_sandbox` 对缺失后端显式返回 `missing_backend`。
- `InProcessBackend` 为确定性顺序降级后端：对 `Gaussian2DMH` + `PrecisionF64` 直接调用 `run_gaussian_mh`，再以 `diagnose_certified` 生成证书，输出链、诊断报告、证书及哈希与直接调用逐位一致；`sim_f32` / `sim_f16` 显式返回 `unsupported_precision`。
- 边界：当前只是接口原型与顺序降级后端，不启动真实 Wasm 组件/宿主运行时，不代表操作系统级安全隔离或资源配额/权限强制。
- 最小检查命令：`moon test -p sandbox --deny-warn`（当前运行 5 项 sandbox 测试；当前无独立 sandbox CLI/demo 入口）。

**整数骨架形式化规格（`proof/`）**

- `proof/moon.pkg` 启用 `proof_enabled = true`；`proof/integer_spec.mbtp` 记录 `Chains` 扁平化索引边界、序列化维度/长度正整数与不越界约束、`next_below` 前置/后置条件、`SandboxConfig` 维度/配额正向约束、循环 `proof_invariant` 与相关引理；`proof/integer_model.mbt` 提供带 `proof_require` / `proof_ensure` / `proof_assert` / `proof_axiomatized` / `proof_reasoning` 契约的可执行整数模型；`serialized_payload_bytes_model`、`dimensions_positive_loop_model`、`serialized_length_valid_model` 与 `rejection_sample_model` 为显式 `proof_axiomatized: true` trusted surface；`serialized_payload_bytes_post` / `serialized_length_invariant` / `next_below_value_accepted` 已弱化为 lowering 可接受谓词。
- `proof/integer_model_test.mbt` 以 3 个固定样例桥接现有 `chain` / `rng` / `sandbox` 行为与整数模型；现有运行时公开 API、chain 序列化格式与既有 golden 哈希保持不变。
- 最小检查命令：`moon check --deny-warn` 与 `moon test -p proof --deny-warn`（3 项桥接测试）；已通过 winget 安装 Z3 5.1.0 并设置 PATH 后，E4207 lowering 错误已修复（`moon prove proof --output-json` stdout 为空），但本机 Windows 上 `moon prove` CLI wrapper 因 `\\?\` 路径规范化在 harness 阶段报 `mkdir "\\\\?"`（退出 1、`harness_error`，不是证明失败）；直接调用 `moonc-prove -emit-only` + `moonc-prove -prove-whyml`（相对路径，`moonc` 内置 Why3 runtime，Z3 5.1.0 在 PATH）证明 9 个 VC（`valid=9`、`invalid=0`、`unknown=0`、`failure=0`）；无 Z3 的 negative control 为 `failure=39 / no prover available`。真实命令、退出码与输出见 `docs/proof-output.json`。
- 边界：9 个可 lowering 验证条件已由 Z3 5.1.0 经直接 `moonc-prove -prove-whyml` 证明（Why3 session `status="valid"`），但 Windows 上 `moon prove` CLI wrapper 仍需规避/修复 `\\?\` 路径 harness 异常；trusted surface 为 4 个 `proof_axiomatized: true` 函数（`rejection_sample_model`、`serialized_payload_bytes_model`、`dimensions_positive_loop_model`、`serialized_length_valid_model`），弱化后的谓词不含精确 payload 乘积等式与 UInt64 模下界，精确语义仅由固定样例桥接测试覆盖。IEEE-754 浮点、区间包含、统计诊断、混合精度与沙箱隔离/配额强制不在本次形式化范围内。

**工程与 CI**

- `scripts/env.ps1` 通过 `vswhere` 与常见 Visual Studio 安装路径查找 MSVC，调用 `Launch-VsDevShell.ps1` 或 `vcvars64.bat` 激活当前会话并验证 `cl.exe`。
- `scripts/verify.ps1` 顺序执行 `moon fmt --check`、`moon check --deny-warn` 与 `wasm`、`wasm-gc`、`js`、`native` 四后端测试。
- `.github/workflows/stable_check.yml` 配置 `ubuntu-latest`、`macos-latest`、`windows-latest` × 四后端矩阵，并为 Windows native 配置 MSVC、为 Linux native 安装 `build-essential`。
- Windows 上运行 MoonBit 工具后，`pkg.generated.mbti` 可能因行尾转换显示为 modified 但 `git diff` 为空（phantom modified）；可使用 `git restore -- .`，或按需 `git restore -- pkg.generated.mbti` 后执行 `git update-index --refresh` 清理，不要提交行尾噪声。

## 🏗️ 架构规划 (Roadmap)

### M0 已完成

- [x] 确定性 RNG（xoshiro256** + SplitMix64）及状态序列化/恢复/哈希。
- [x] 纯 MoonBit 确定性数学原语（`det_exp` / `det_log` / `det_sqrt`）、`ApproxError` 与 `Interval` 外扩算术。
- [x] `Chains` 数据模型、`ChainMetadata`、规范二进制序列化、`bitwise_equal` 与链哈希。
- [x] 最小对称随机游走 MH 与 Gibbs 接口及 observer 映射。
- [x] 非对称提议 MH（`AsymmetricProposalStrategy` / `AsymmetricRandomWalkProposal` / `run_mh_asymmetric`），显式前向/反向对数密度比与跨后端 golden 哈希。
- [x] 结构化 split R-hat / ESS / MCSE 诊断与 `DiagnosticStatus` 分类。
- [x] 区间认证诊断与三态证书（`Proven` / `Undecidable` / `Failed`），含 R-hat/MCSE 区间传播、ESS 保守界和证书哈希/序列化。
- [x] 2D Gaussian MH 与 2D Ising checkerboard Gibbs 端到端实验。
- [x] 混合精度与跨后端误差传播实验套件（`f64` / 软件模拟 `sim_f32` / `sim_f16` + `diagnose_certified` 区间与覆盖标记、规范文本序列化与 golden 哈希）。
- [x] Python/NumPy/SciPy 固定 fixture 参考对拍、ArviZ split R-hat 参考与差异报告；ArviZ bulk ESS/mean MCSE 为信息性记录，不冒充等价估计器。
- [x] 最小 Wasm/Agent 沙箱执行接口原型（`sandbox/`：配置与能力/配额声明、执行请求/结果、审计日志、可替换 `SandboxBackend` 钩子、确定性顺序降级后端与显式错误；不代表系统级隔离或配额强制）。
- [x] 整数骨架 `.mbtp` 规格与验证边界工件（`proof/`：整数不变量、`proof_*` 契约、trusted surface 标注和 3 个桥接测试；9 个可 lowering 验证条件已由 Z3 5.1.0 经直接 `moonc-prove -prove-whyml` 证明，4 个 trusted surface，Windows 上 `moon prove` CLI wrapper 报 harness anomaly）。
- [x] 四后端 golden 哈希测试、Windows MSVC 激活脚本、跨后端验证脚本与 CI 矩阵定义。

### 计划中 / 未实现

- [ ] 与 Stan / ArviZ / coda / MCMCChains.jl 等参考实现进行完整系统对拍（当前已补强固定 fixture 的 Python/NumPy/SciPy 与 ArviZ split R-hat 参考，见 `parity/` 与 `tools/`）。
- [ ] 自适应 MH、HMC / NUTS、并行回火、slice sampling。
- [ ] 真实 Wasm 组件/宿主运行时、操作系统级安全隔离与强制资源配额/权限策略执行（当前仅有接口原型与确定性顺序降级后端）。
- [ ] 修复 Windows 上 `moon prove` CLI wrapper 的 `\\?\` 路径 harness 异常，并消除 4 个 `proof_axiomatized` trusted surface、恢复精确 payload 乘积等式/循环模型/溢出建模（当前 9 个可 lowering 验证条件已由直接 `moonc-prove -prove-whyml` + Z3 5.1.0 证明，真实输出见 `docs/proof-output.json`）。

## 🚀 跨后端一致性与验证基线

### 跨后端测试结果

以下结果来自本机实际运行（Windows x64 + MSVC `14.44.35207`，MoonBit `0.1.20261218` / `moonc v1.0.0-rc3+59b6157b9`）：

| 后端 | 命令 | 结果 | 说明 |
| --- | --- | --- | --- |
| `wasm` | `moon test --target wasm --deny-warn` | **70 passed / 0 failed** | 默认 `preferred_target` |
| `wasm-gc` | `moon test --target wasm-gc --deny-warn` | **70 passed / 0 failed** | 四后端一致 |
| `js` | `moon test --target js --deny-warn` | **70 passed / 0 failed** | 四后端一致 |
| `native` | `moon test --target native --deny-warn` | **70 passed / 0 failed** | Windows x64 + MSVC `14.44.35207`，经 `scripts/env.ps1` 激活 |

wasm / wasm-gc / js / native 四后端各 **70 passed / 0 failed**；`moon fmt --check`、`moon check --deny-warn` 与 `pwsh -File .\scripts\verify.ps1` 通过（Windows x64 + MSVC `14.44.35207`）。默认后端 `moon test --deny-warn` 为 **70 passed / 0 failed**。

### 跨后端 golden 事实

以下配置产生完全相同的链哈希与诊断哈希，并在 `experiment/experiment_test.mbt` 中硬编码断言（wasm / wasm-gc / js / native 四后端实测一致）：

| 实验 | 配置 | 诊断状态 | 链哈希（FNV-1a 64） | 诊断哈希（FNV-1a 64） |
| --- | --- | --- | --- | --- |
| 2D Gaussian MH | seed=2026, 8 chains, 2000 steps, burn-in 300 | `trusted` | `9033267802878035295` | `7566172569417617052` |
| 2D Ising Gibbs | seed=4242, 8 chains, 1600 steps, burn-in 300, 6×6, beta=0.3 | `trusted` | `212066465830092346` | `5110848853310869545` |
| 2D Gaussian 非对称 MH | `AsymmetricRandomWalkProposal(2, 1.0, 1.3)`, seed=2028, 8 chains, 4000 steps, burn-in 500 | `trusted` | `9291129376794550844` | `6725679070547777551` |

混合精度实验套件固定配置 golden（`experiment/mixed_precision_test.mbt` 硬编码断言；wasm / wasm-gc / js / native 四后端实测一致）：

| 实验 | 配置 | 接受率 | 链哈希 | 诊断哈希 | 规范文本哈希 |
| --- | --- | --- | --- | --- | --- |
| 2D Gaussian MH (`f64`) | seed=2024, 4 chains, 250 steps, burn-in 50, scale=1.1 | 0.691 | `3271762360128511071` | `16021490037239663410` | `15796413333811559112` |
| 2D Gaussian MH (`sim_f32`) | 同上 | 0.691 | `12973448680154756919` | `9957446642210064736` | `8651756802725718817` |
| 2D Gaussian MH (`sim_f16`) | 同上 | 0.683 | `3084304418068579363` | `14152146442073386685` | `17596946203380213701` |
| 2D Ising Gibbs (`f64`) | seed=4242, 4 chains, 120 steps, burn-in 20, size=4, beta=0.3 | 1.0 | `11686785285317667368` | `1908322809518593718` | `5808180413276893721` |
| 2D Ising Gibbs (`sim_f32`) | 同上 | 1.0 | `11686785285317667368` | `1908322809518593718` | `9737852687081990184` |
| 2D Ising Gibbs (`sim_f16`) | 同上 | 1.0 | `17711974131914019600` | `1758650542852721483` | `15696329193810843312` |

本地实测环境：

- OS：Windows 11（NT 10.0.26200.0），x64。
- 工具链：MoonBit `0.1.20261218`（`moonc v1.0.0-rc3+59b6157b9`）。
- C 编译器：MSVC `14.44.35207`，Windows SDK `10.0.26100.0`，`cl.exe` `19.44.35230`。
- Python：3.12.0；NumPy 2.5.4；SciPy 1.18.1；ArviZ 1.4.0（pip 安装）；Z3 5.1.0（winget 安装）；opam 2.6.1（winget 安装，当前 MoonBit 使用内置 Why3 runtime）。

诚实说明：M0 尚未与 Stan、ArviZ 等做完整系统数值对照；当前外部对拍仅覆盖 `tools/reference_fixture.json` 的固定 RNG / detmath / Chains fixture（Python 标准库 + NumPy + SciPy detmath 参考与 ArviZ 1.4.0 split R-hat 参考；ArviZ bulk ESS/mean MCSE 与项目 Geyer ESS/MCSE 估计器定义不同，仅作信息性记录），外部对拍为参考实现验证，不是机器检查证明或统计收敛证明。当前跨后端一致性来自跨后端 golden 哈希、规范序列化往返与内部测试（非对称 MH、混合精度与参考对拍已在 wasm/wasm-gc/js/native 四后端实测一致）。非对称 MH 当前只覆盖具体非对称提议实现，不代表任意提议下的收敛/遍历性证明；降低精度为确定性软件模拟，不是硬件 f16/f32 认证；区间界为工程区间，不是形式化证明；整数骨架 `.mbtp` 的 9 个可 lowering 验证条件已由 Z3 5.1.0 经直接 `moonc-prove -prove-whyml` 证明（`valid=9`、`unknown=0`、`failure=0`；Windows 上 `moon prove` CLI wrapper 当前因 `\\?\` 路径规范化报 harness 异常；真实输出见 `docs/proof-output.json`），另有 4 个 `proof_axiomatized` trusted surface 与精确 payload 乘积等式仅由桥接测试覆盖，不能外推到浮点/区间/统计结论。

## 🧪 测试 & CI

### 当前验证基线

`moon fmt --check`、`moon check --deny-warn`、`moon test --deny-warn` 与 wasm/wasm-gc/js/native 四后端 **70/70** 通过；`pwsh -File .\scripts\verify.ps1` 通过（Windows x64 + MSVC `14.44.35207`）。

| 包 | 测试数 | 覆盖重点 |
| --- | --- | --- |
| 根包 | 1 | 模块元数据导出 |
| `rng` | 7 | SplitMix64/xoshiro256** 参考向量、状态序列化/恢复/克隆、哈希、非法状态、拒绝采样 |
| `detmath` | 10 | 精度与特殊值、逐位常量、`next_up`/`next_down`、区间外扩、定义域错误、误差描述符 |
| `chain` | 5 | 维度与索引、元数据、形状校验、`bitwise_equal`、序列化往返与损坏输入 |
| `kernel` | 9 | 对称 MH 与 Gibbs 原测试 + 非对称提议解析密度、确定性/复现性、接受/拒绝与密度比修正、边界状态与错误路径 |
| `diag` | 15 | 原 6 项点估计诊断 + 区间认证三态证书、ESS 保守界、阈值边界、证书序列化/哈希与损坏输入拒绝 |
| `experiment` | 12 | 两个端到端实验、物理范围、golden 哈希、序列化往返、非法参数、非对称 MH golden、混合精度量化确定性、覆盖关系、规范文本往返/损坏拒绝与套件 golden |
| `parity` | 3 | fixture 精确/容差对拍（RNG、detmath、Chains 与诊断）、缺失 fixture 显式 skipped、损坏/不支持 fixture 拒绝 |
| `sandbox` | 5 | 接口原型：配置/能力/配额声明与 `SBX1` 序列化往返、非法配置/维度/精度/请求/缺失后端/内核错误显式返回、审计 `AUD1` 字段完整性与确定性哈希、可替换后端钩子、顺序降级后端与直接调用逐位一致 |
| `proof` | 3 | 整数骨架模型桥接：Chains 索引、序列化长度/维度、`next_below` 范围、`SandboxConfig` 正向约束；`.mbtp` 规格与契约检查 |

### GitHub Actions 工作流

`.github/workflows/stable_check.yml` 定义单个 `verify` job 的矩阵：

| Job / 工作流 | 矩阵与职责 | 环境准备 | 阻塞条件 |
| --- | --- | --- | --- |
| `stable-check` / `verify (<os>, <backend>)` | `ubuntu-latest`、`macos-latest`、`windows-latest` × `wasm`、`wasm-gc`、`js`、`native`，共 12 个矩阵项；每项运行 `moon fmt --check`、`moon check --deny-warn`、`moon test --target <backend> --deny-warn` | `moonbit-community/setup-moonbit@04293a8a813bfd4b6c2fce22701b52ae1050d100`；Windows native 使用 `ilammy/msvc-dev-cmd@v1` 并检查 `where cl`；Linux native 安装 `build-essential` 并检查 `cc --version`；macOS native 检查本地 C 编译器 | `continue-on-error: false`，任一步骤非零退出即该矩阵项失败；`fail-fast: false` 仅避免一个矩阵项失败时取消其余项 |

GitHub Actions `stable-check` 已在当前仓库实际运行成功（3 OS × 4 后端 12 个矩阵项通过；历史验证基线提交 `50d29c1`，v0.2.2 发布前最新 main 验证运行 `51953398876`）；后续改动仍以实际 CI 运行结果为准。

### 本地复现命令（PowerShell）

```powershell
moon fmt --check
moon check --deny-warn
moon test --deny-warn
moon test --target wasm --deny-warn
moon test --target wasm-gc --deny-warn
moon test --target js --deny-warn
. .\scripts\env.ps1
moon test --target native --deny-warn
pwsh -File .\scripts\verify.ps1
moon run cmd/main
moon run cmd/main -- experiment
python tools/gen_reference.py --output tools/reference_fixture.json
moon run tools/parity_check -- tools/reference_fixture.json
```

## ⚡ 性能基准

跨后端混合精度性能基准入口位于 `bench/`，复用 `experiment` 的固定 6 配置套件（2D Gaussian MH / 2D Ising Gibbs × `f64` / `sim_f32` / `sim_f16`），不改变链结果、公开 API 或既有 golden 哈希。

```powershell
moon run --release bench
moon run --release --target wasm bench
moon run --release --target wasm-gc bench
moon run --release --target js bench
. .\scripts\env.ps1
moon run --release --target native bench
# 可选：指定每个配置的重复次数（默认 20）
moon run --release --target wasm bench -- 50
```

每条输出记录模型、精度、seed、n_chains、n_steps、burn_in、重复次数、实际耗时（`env.now()` 毫秒粒度）、链哈希、接受率、诊断状态/哈希与证书状态；参考结果、计时环境与波动说明见 [docs/BENCHMARK.md](docs/BENCHMARK.md)。计时结果不写入单元测试断言，仅作机器/后端相关的参考，不构成统计收敛证明或生产性能保证。发布说明见 [docs/RELEASE_NOTES.md](docs/RELEASE_NOTES.md)。

## 🎯 定位与价值

- **场景明确**：面向统计物理随机模拟、MCMC 收敛诊断、可复现随机计算与 Wasm 优先数值基础设施。
- **跨后端 bit-exact**：把确定性随机源、确定性数学内核、规范化链序列化与 golden 哈希作为默认契约，而不是事后附加的测试选项。
- **生态互补**：补齐 MoonBit 随机模拟与诊断基础设施空白，与数值/代数生态互补，不重复造通用数学轮子，也不声称替代成熟 MCMC 平台。
- **可控工程体量与诚实边界**：明确区分“已实现 / 已测试 / 未证明”；当前是 M0 研究原型，不是完整统计认证库。

## 🛡️ 验证边界摘要

- **已证明**：`proof/` 整数骨架中由 lowering 生成的 9 个验证条件已由 Z3 5.1.0 经 `moonc-prove -prove-whyml`（moonc 内置 Why3 runtime）证明通过（Why3 report `valid=9, invalid=0, timeout=0, oom=0, step_limit=0, unknown=0, failure=0`；目标列表与真实输出见 `docs/proof-output.json`）。本机 Windows 上 `moon prove proof --output-json` 的 E4207 lowering 错误已修复（stdout 为空、`.mlw`/`.mi` 正常生成），但 CLI wrapper 在求解器前因 `\\?\` 路径规范化报 `mkdir "\\\\?"`（`harness_error`，退出 1）；无 Z3 的 negative control 为 `failure=39 / no prover available`。Trusted surface 共 4 个（`rejection_sample_model`、`serialized_payload_bytes_model`、`dimensions_positive_loop_model`、`serialized_length_valid_model`，均为 `proof_axiomatized: true`）；精确 payload 乘积等式与循环实现未由求解器证明，仅由固定样例桥接测试覆盖；仓库不包含 Lean / Coq / Isabelle 证明产物或提交的 Why3 session 构建产物。
- **已测试**：70 项单元测试与跨后端集成测试、wasm/wasm-gc/js/native 四后端 70/70 通过（Windows x64 + MSVC `14.44.35207`，`pwsh -File .\scripts\verify.ps1` 通过）、跨后端 golden 哈希（含非对称 MH 与混合精度套件）、Python/NumPy/SciPy 固定 fixture 与 ArviZ split R-hat 对拍（exact 73/73、tolerance 74/74、failures=0）、规范文本序列化往返、沙箱接口原型与审计日志哈希、整数骨架模型桥接测试（`.mbtp` 规格通过 `moon check`；9 个可 lowering 验证条件已由 Z3 5.1.0 经直接 `moonc-prove -prove-whyml` 证明，真实输出见 `docs/proof-output.json`）、区间证书与覆盖关系、诊断状态分类、非法输入拒绝。
- **未覆盖**：形式化正确性、统计收敛保证、所有目标分布与参数设置、真实 Wasm 宿主/操作系统级安全隔离与强制配额/权限执行（当前仅有 `sandbox` 接口原型与顺序降级后端）、全部编译器与硬件组合。`detmath` 的误差界是工程界而非机器检查证明；R-hat/ESS/MCSE 是点估计，区间认证三态证书只是工程区间包络与既有阈值的分类，均非统计证书或机器检查证明；ESS 在 Geyer pair 区间跨零时使用保守截断界并标注 `ess_conservative = true`；非对称 MH 仅覆盖具体非对称均匀随机游走实现，不代表任意提议下的收敛/遍历性证明；降低精度为确定性软件模拟，不是硬件 f16/f32 认证；区间界为工程区间，不是形式化证明；外部对拍为参考实现验证，不是机器检查证明，且当前仅覆盖固定 fixture（SciPy 用于 detmath、ArviZ bulk ESS/mean MCSE 仅作信息性参考）；xoshiro256** 是非密码学 PRNG；沙箱能力/配额字段仅声明且不强制，审计日志不构成安全边界证明；整数骨架仅覆盖 9 个已证明的可 lowering 验证条件与 4 个 `proof_axiomatized` trusted surface，精确 payload 乘积等式与循环实现未由求解器证明；Windows 上 `moon prove` CLI wrapper 仍因 `\\?\` 路径 harness 异常无法直接完成证明；浮点、区间、统计、混合精度与沙箱隔离/配额强制不在本次形式化范围内。

详细边界、已知风险与复现方式见 [docs/verification-boundary.md](docs/verification-boundary.md)，包依赖、数据布局与算法说明见 [docs/architecture.md](docs/architecture.md)。

## 📄 License

Apache License 2.0，见 [LICENSE](LICENSE)。
