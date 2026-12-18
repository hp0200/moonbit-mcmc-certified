# moonbit-mcmc-certified

**项目定位**：面向 2026 MoonBit 黑客松（工具库 / 科学计算 / 统计物理 / AI 可信计算方向）的 **跨后端 bit-exact MCMC 采样与诊断库**。当前交付 **M0 最小可运行闭环**：确定性随机源、确定性数值内核、链数据模型、最小 MH/Gibbs 核、结构化收敛诊断，以及四后端（wasm / wasm-gc / js / native）逐位一致性验证。

> 诚实声明：本项目目前是 M0 研究原型，不是完整的“已认证”统计库。已实现、已测试的内容与未实现、未证明的边界在 [docs/verification-boundary.md](docs/verification-boundary.md) 中明确区分。

## 研究问题

在有限精度浮点与多后端执行环境中，**MCMC 收敛诊断与统计量何时可信？**

- 同一随机种子在 wasm、wasm-gc、js、native 上是否生成逐位相同的链与诊断结果？
- 当数值内核不依赖平台 `libm` 与平台随机源时，近似误差与区间包络如何被明确记录？
- Gelman-Rubin R-hat、ESS、MCSE 等点估计诊断的适用条件、启发式阈值与失效模式是什么？
- 哪些性质只是“在测试用例上验证”，哪些尚缺形式化证明或统计证书？

## 核心特性

### 已实现并测试（M0）

- **跨后端 bit-exact 执行**：xoshiro256** + SplitMix64 确定性 RNG；规范字节序状态/链序列化；FNV-1a 64 位指纹；四后端 golden 哈希测试保证同一配置输出逐位一致。
- **确定性数值内核**：`det_exp`、`det_log`、`det_sqrt` 仅使用 IEEE-754 基本运算、整数位操作、多项式/级数与 Newton 迭代，不调用平台 `libm`；提供 `ApproxError` 工程误差界与 `Interval` 外扩区间算术（加、减、乘、除、exp、log、sqrt）。
- **链数据模型**：`Chains` 表示 `n_chains × n_steps × n_params` 扁平化数据、元数据（seed / model / kernel）、规范二进制序列化/反序列化、`bitwise_equal`（逐位比较，区分 `-0.0` 与 `+0.0` 及 NaN payload）与确定性哈希。
- **最小 MCMC 内核**：对称随机游走 Metropolis-Hastings（`ProposalStrategy` 策略抽象）与 Gibbs（`GibbsSampler` 策略抽象 + observer 映射）；内核只依赖 `rng`、`detmath`、`chain`，不触碰平台随机数与平台数学函数。
- **结构化诊断**：split Gelman-Rubin R-hat、基于 Geyer initial positive sequence 的 ESS、MCSE 点估计；输出 `DiagnosticReport` 与 `DiagnosticStatus`（`Trusted` / `LowEss` / `HighRhat` / `DegenerateVariance` / `NonFinite` / `InsufficientSamples`），而不是简单返回 bool。
- **端到端实验**：2D 高斯目标随机游走 MH 与 2D Ising 模型 checkerboard Gibbs（周期边界）；同一种子生成相同链哈希与诊断哈希，并在四个后端上验证 golden 值。
- **工程与 CI**：Windows MSVC 环境激活脚本、四后端验证脚本、跨后端 GitHub Actions 矩阵。

### 计划中 / 未覆盖（不夸大）

- **形式化证明**：当前**没有任何形式化证明或机器检查证明**。区间与误差类型是工程界；R-hat / ESS / MCSE 是有限样本点估计，不是统计证书。
- **更丰富的采样器**：非对称提议 MH、自适应 MH、HMC / NUTS、并行回火、slice sampling 等尚未实现。
- **统计验证深度**：尚未与 Stan / ArviZ 等参考实现做系统对照，也未覆盖极端病态后验、强自相关或重尾目标。
- **Wasm / Agent 沙箱**：本库以 `wasm` 为首选目标、以确定性执行为基础，但能力沙箱、资源限制与 Agent 权限策略尚未实现。
- **跨平台穷尽性**：bit-exact 已在当前机器四后端实测；Linux/macOS native 及不同编译器版本由 CI 覆盖，但并非对所有未来工具链的形式化保证。

## 本地运行

环境要求：MoonBit `0.1.20261207`（或兼容版本）。Windows 的 `native` 后端需要 MSVC Build Tools 与 Windows SDK；独立 LLVM / MinGW 当前不足以编译 MoonBit Windows native runtime。

```powershell
# 格式、检查与默认后端测试
moon fmt
moon fmt --check
moon check --deny-warn
moon test --deny-warn

# 四后端测试
moon test --target wasm --deny-warn
moon test --target wasm-gc --deny-warn
moon test --target js --deny-warn

# Windows native：先在当前 PowerShell 会话激活 MSVC 环境
. .\scripts\env.ps1
moon test --target native --deny-warn

# 一键运行格式检查 + 检查 + 四后端测试
pwsh -File .\scripts\verify.ps1

# 运行 M0 端到端演示（2D Gaussian MH + 2D Ising Gibbs）
moon run cmd/main
```

本地实测结果（2026-12-18，Windows x64，MoonBit `0.1.20261207`）：`wasm`、`wasm-gc`、`js`、`native` 四个后端均为 **37 passed / 0 failed**，且 2D Gaussian MH 与 2D Ising Gibbs 的链哈希与诊断哈希在四后端一致。

## 目录结构

```text
.
├─ moon.mod                      # 模块元数据（repository / keywords / description）
├─ moon.pkg                      # 根包
├─ moonbit-mcmc-certified.mbt    # 根包导出与元数据入口
├─ rng/                          # 确定性 xoshiro256** / SplitMix64 随机源
├─ detmath/                      # det_exp / det_log / det_sqrt、误差类型、Interval
├─ chain/                        # Chains 数据模型、元数据、序列化、bitwise_equal
├─ kernel/                       # MH / Gibbs 策略抽象与最小实现
├─ diag/                         # R-hat / ESS / MCSE 与 DiagnosticReport
├─ experiment/                   # 2D Gaussian MH / 2D Ising Gibbs 端到端实验
├─ scripts/                      # env.ps1（MSVC 激活）、verify.ps1（四后端验证）
├─ docs/                         # verification-boundary.md、architecture.md
├─ cmd/main/                     # M0 端到端演示 CLI
└─ .github/workflows/            # 跨后端 CI
```

## 验证边界摘要

- **已证明**：无（M0 不包含形式化证明）。
- **已测试**：单元测试、跨后端 golden 哈希、序列化往返、诊断状态分类、四后端运行结果一致。
- **未覆盖**：形式化正确性、统计收敛保证、所有目标分布/参数设置、安全沙箱、全部编译器与硬件组合。

详细边界、测试矩阵与风险见 [docs/verification-boundary.md](docs/verification-boundary.md)，M0 架构与数据流见 [docs/architecture.md](docs/architecture.md)。

## 参赛与 AI 辅助开发说明

- 本项目面向 2026 MoonBit 黑客松的“工具库 / 科学计算 / 统计物理 / AI 可信计算”方向。
- 代码与文档在 AI 编程助手辅助下完成；所有测试结论均来自实际运行的 `moon` 命令，未伪造未运行的结果。
- 未实现或未验证的能力均在上文与验证边界文档中明确标注。

## 许可证

Apache-2.0，见 [LICENSE](LICENSE)。
