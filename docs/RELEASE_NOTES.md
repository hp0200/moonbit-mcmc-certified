# Release Notes — v0.2.0

本发布说明对应 `moon.mod` 的 `0.2.0` 版本基线。本次后续提交仅补充跨后端性能基准与发布说明文档，不变更版本号、公开 API 语义、chain 序列化格式、既有 golden 哈希或 CI 工作流，也不执行 `moon publish`。

## 版本概览

- 模块：`hp0200/moonbit-mcmc-certified`
- 版本：`0.2.0`
- 许可：Apache-2.0
- 首选目标：`wasm`

## v0.2.0 主要模块与能力

- **`rng`**：xoshiro256** + SplitMix64 确定性随机源、状态序列化/恢复、FNV-1a 状态/输出哈希。
- **`detmath`**：纯 MoonBit 确定性 `det_exp` / `det_log` / `det_sqrt`、`ApproxError` 工程误差界与 `Interval` 外扩算术。
- **`chain`**：`Chains` / `ChainMetadata`、扁平化布局、`MCMC` v1 规范二进制序列化、`bitwise_equal` 与链哈希。
- **`kernel`**：对称随机游走 MH、非对称提议 MH、Gibbs 接口与 observer 映射。
- **`diag`**：split R-hat、Geyer ESS、MCSE、`DiagnosticReport`、`diagnose_certified` 三态证书（`Proven` / `Undecidable` / `Failed`）与 `CERT` v1 序列化/哈希。
- **`experiment`**：2D Gaussian MH、2D Ising Gibbs、混合精度与误差传播套件（`f64` / `sim_f32` / `sim_f16`、`MPX1`）。
- **`parity` / `tools`**：Python/NumPy 固定 fixture 参考对拍、`parity_check` CLI 与差异报告。
- **`sandbox`**：最小 Wasm/Agent 沙箱执行接口原型、`SBX1` / `AUD1` 规范文本、可替换 `SandboxBackend` 与确定性顺序降级后端。
- **`proof`**：整数骨架 `.mbtp` 规格与 `.mbt` 契约、3 个桥接测试，以及显式 trusted surface 标注。
- **`cmd/main` / `bench`**：最小演示入口 `moon run cmd/main`、混合精度实验套件入口与跨后端性能基准入口。

## 验证基线

- 测试总数：**70**（原有 67 + 3 个 `proof` 整数骨架模型桥接测试）。
- 在本机 Windows x64 + MSVC `14.44.35207` 环境下：`moon fmt --check`、`moon check --deny-warn`、`pwsh -File .\scripts\verify.ps1` 通过；wasm / wasm-gc / js / native 四后端均为 **70 passed / 0 failed**。
- 外部 fixture 对拍：`status=passed`，`exact=73/73`，`tolerance=52/52`，`failures=0`。
- 跨后端性能基准：见 [docs/BENCHMARK.md](BENCHMARK.md)（wasm / wasm-gc / js 实测参考计时；native 命令需在激活 MSVC 后手动执行）。

## 诚实边界

- 当前没有机器检查的形式化证明产物；`proof/` 的 `.mbtp` 规格与 `.mbt` 契约仅通过 `moon check --deny-warn` 的类型/语法检查。
- 本机缺少 Why3 与 Z3/CVC5/Alt-Ergo，`moon prove` 未成功执行；所有引理、前置/后置条件、`proof_assert` 与循环 `proof_invariant` 义务仍为待求解器证明目标；`rejection_sample_model` 为显式 `proof_axiomatized: true` trusted surface。
- IEEE-754 浮点、区间包含、统计诊断、混合精度与沙箱隔离/配额强制不在整数骨架形式化范围内。
- 区间证书为工程区间传播，不是统计收敛证明；R-hat/ESS/MCSE 是点估计；外部参考对拍为固定 fixture 的参考实现验证；混合精度低精度模式为确定性软件模拟，不是硬件 f16/f32 认证。
- 沙箱为接口原型与顺序降级后端，不提供操作系统级安全隔离、真实 Wasm 宿主或资源配额/权限强制。
- 性能基准的计时结果与机器、后端、编译选项及系统负载相关，仅作参考，不是生产性能或统计收敛保证；计时不写入单元测试断言。

详细边界与复现命令见 [docs/verification-boundary.md](verification-boundary.md)，架构说明见 [docs/architecture.md](architecture.md)。
