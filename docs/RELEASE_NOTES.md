# Release Notes — v0.2.2

本发布说明对应 `moon.mod` 的 `0.2.2` 版本基线。`0.2.2` 是补丁版本，将 `main` 已合入的验收证据补强与文档修正同步到 mooncakes 与 GitHub Release 包内容：实际 SciPy/ArviZ 参考对拍、真实 Why3/Z3 证明输出记录及旧基线/phantom `.mbti` 文档修正；不改变公开 API 语义、chain 序列化格式、既有 golden 哈希或 CI 配置。

## v0.2.2 补丁内容

- **SciPy 1.18.1 + ArviZ 1.4.0 实际参考对拍**：`tools/gen_reference.py` 使用 SciPy 1.18.1（detmath 参考）与 ArviZ 1.4.0 split R-hat 参考重新生成 fixture 与嵌入快照；`parity/` 对拍 `status=passed`、`exact=73/73`、`tolerance=74/74`、`failures=0`；ArviZ bulk ESS/mean MCSE 因估计器定义不同仅作信息性记录。
- **真实 Why3/Z3 证明输出**：Z3 5.1.0 下修复 `proof/` 的 E4207 lowering 错误，直接 `moonc-prove -emit-only` + `moonc-prove -prove-whyml` 证明 9 个 VC（report `valid=9`、`invalid=0`、`timeout=0`、`oom=0`、`step_limit=0`、`unknown=0`、`failure=0`）；保留 4 个 `proof_axiomatized: true` trusted surface（`rejection_sample_model`、`serialized_payload_bytes_model`、`dimensions_positive_loop_model`、`serialized_length_valid_model`）；Windows 上 `moon prove` CLI wrapper 的 `\\?\` harness 异常与无 Z3 negative control 一并记录在 `docs/proof-output.json`。
- **文档修正**：修正旧基线引用、README/README.mbt.md phantom `.mbti` 处理说明与 sandbox/proof 最小检查命令；README 徽章、元信息行、当前版本段落与文档导航统一到 v0.2.2。
- **版本与兼容性**：`moon.mod`、根包 `version()`、根测试、README 徽章/元信息、`docs/RELEASE_NOTES.md` 与当前基线文档统一为 `0.2.2`；测试总数保持 **70**，`wasm` / `wasm-gc` / `js` / `native` 四后端基线保持通过；不改变公开 API 语义、chain 序列化格式、既有 golden 哈希、业务逻辑或 CI 工作流。
- **发布流程**：本次只创建版本升级 PR；未执行 `moon publish`，未打 tag，不自动合并；维护者本地复验并合并后手动发布。

### v0.2.2 诚实边界

- 形式化证明仅限 `proof/` 整数骨架中由 lowering 生成的 9 个验证条件（Z3 5.1.0 经直接 `moonc-prove -prove-whyml`；Windows 上 `moon prove` CLI wrapper 仍因 `\\?\` 路径规范化报 `harness_error`，E4207 已消除），4 个 `proof_axiomatized: true` trusted surface 与精确 payload 乘积等式未由求解器证明，仅由固定样例桥接测试覆盖。
- 外部参考对拍仅覆盖固定 fixture（SciPy 用于 detmath、ArviZ split R-hat 参考；ArviZ bulk ESS/mean MCSE 仅作信息性记录），未做 Stan / ArviZ / coda / MCMCChains.jl 系统级对拍；区间证书是工程区间传播，不是统计收敛证明或机器检查证明；R-hat / ESS / MCSE 是点估计；`sandbox` 仅为接口原型；混合精度为确定性软件模拟；benchmark 计时仅作参考。
- 详细边界与复现命令见 [docs/verification-boundary.md](verification-boundary.md)，完整历史基线见下方 v0.2.1 / v0.2.0 记录。

## v0.2.1 历史发布记录

本发布说明对应 `moon.mod` 的 `0.2.1` 版本基线。`0.2.1` 是基于 `0.2.0` 的编译器兼容与文档补丁版本，用于让 mooncakes 包包含新版 MoonBit 编译器 `E0102 (pub_struct_all_private)` 兼容修复，并纳入 `0.2.0` 后续的开发复盘、验收证据与文档修正。

## v0.2.1 补丁内容

- **编译器兼容**：全局清理 23 处字段全为 `priv` 的 `pub struct` 不透明公开类型，移除冗余 `pub` 与字段 `priv`，改为抽象 `struct` 声明；`pkg.generated.mbti` 同步为 `type` 导出，公开类型、构造函数与方法保持不变。
- **文档与证据映射**：纳入 `docs/DEVELOPMENT_RETROSPECTIVE.md`、`docs/ACCEPTANCE_EVIDENCE.md`；README 增加文档导航并注明 `tools/parity_check` 仅支持 `native` / `wasm`、`moon prove` 需外部 SMT solver（`moonc` 内置 Why3 runtime）；修正 `docs/architecture.md` 混合精度外部对拍措辞与 `docs/verification-boundary.md` CI 状态说明。
- **验收证据补强（Issue #19，版本保持 0.2.1）**：安装 ArviZ 1.4.0，`tools/gen_reference.py` 实际使用 SciPy 1.18.1（detmath 参考）与 ArviZ split R-hat 参考并重新生成 fixture/嵌入快照；`parity/` 对拍 `status=passed`、`exact=73/73`、`tolerance=74/74`、`failures=0`；通过 winget 安装 Z3 5.1.0，修复 `proof/` 的 20 条 E4207 lowering 错误后，`moon prove proof --output-json` 不再产生诊断（`.mlw`/`.mi` 正常生成），但 Windows 上 CLI wrapper 在 harness 阶段因 `\\?\` 路径规范化报 `harness_error`；直接 `moonc-prove -emit-only` + `moonc-prove -prove-whyml` 用 Z3 5.1.0 证明 9 个 VC（`valid=9`、`invalid=0`、`unknown=0`、`failure=0`；negative control 无 Z3 时 `failure=39 / no prover available`），真实输出保存在 `docs/proof-output.json`；4 个 `proof_axiomatized: true` trusted surface；同步修正旧基线引用、README phantom `.mbti` 处理说明与 sandbox/proof 最小检查命令。
- **版本与兼容性**：`moon.mod`、根包 `version()`、测试断言、README 徽章/元信息与发布说明统一为 `0.2.1`；测试总数保持 **70**，`wasm` / `wasm-gc` / `js` / `native` 四后端基线保持通过；不改变公开 API 语义、chain 序列化格式、既有 golden 哈希、业务逻辑或 CI 工作流。
- **发布流程**：本次只创建版本升级 PR；未执行 `moon publish`，未打 tag；需维护者本地复验并合并后手动发布。

### v0.2.1 诚实边界

- 本补丁保持版本 0.2.1，不新增版本号；形式化证明仅限 `proof/` 整数骨架 9 个可 lowering 验证条件（Z3 5.1.0 经直接 `moonc-prove -prove-whyml`），不涉及浮点/区间/统计/沙箱隔离或硬件 f16/f32 认证；外部对拍仍为固定 fixture 参考验证。
- 既有诚实边界继续适用：区间证书是工程区间传播，不是统计收敛证明或机器检查证明；R-hat / ESS / MCSE 是点估计；`proof/` 的 9 个可 lowering VC 已由 Z3 5.1.0 经直接 `moonc-prove -prove-whyml` 证明，Windows 上 `moon prove` CLI wrapper 因 `\\?\` harness 异常失败（E4207 已消除），trusted surface 共 4 个（`rejection_sample_model`、`serialized_payload_bytes_model`、`dimensions_positive_loop_model`、`serialized_length_valid_model`），精确 payload 乘积等式仅由桥接测试覆盖；外部对拍仅覆盖固定 fixture（SciPy 用于 detmath、ArviZ 1.4.0 split R-hat 参考；ArviZ bulk ESS/mean MCSE 因估计器不同仅作信息性记录）；`sandbox` 仅为接口原型；混合精度为确定性软件模拟；benchmark 计时仅作参考。
- 详细边界与复现命令见 [docs/verification-boundary.md](verification-boundary.md)，完整 0.2.0 基线能力见下方。

## v0.2.0 基线

`0.2.0` 发布基线对应 `moon.mod` 的 `0.2.0`；其后续文档提交补充了跨后端性能基准与发布说明文档，不变更版本号、公开 API 语义、chain 序列化格式、既有 golden 哈希或 CI 工作流，也未执行 `moon publish`。

### 版本概览

- 模块：`hp0200/moonbit-mcmc-certified`
- 版本：`0.2.0`
- 许可：Apache-2.0
- 首选目标：`wasm`

### v0.2.0 主要模块与能力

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

### v0.2.0 验证基线

- 测试总数：**70**（原有 67 + 3 个 `proof` 整数骨架模型桥接测试）。
- 在本机 Windows x64 + MSVC `14.44.35207` 环境下：`moon fmt --check`、`moon check --deny-warn`、`pwsh -File .\scripts\verify.ps1` 通过；wasm / wasm-gc / js / native 四后端均为 **70 passed / 0 failed**。
- 外部 fixture 对拍：`status=passed`，`exact=73/73`，`tolerance=52/52`，`failures=0`。
- 跨后端性能基准：见 [docs/BENCHMARK.md](BENCHMARK.md)（wasm / wasm-gc / js 实测参考计时；native 命令需在激活 MSVC 后手动执行）。

### v0.2.0 基线诚实边界

- 当前没有机器检查的形式化证明产物；`proof/` 的 `.mbtp` 规格与 `.mbt` 契约仅通过 `moon check --deny-warn` 的类型/语法检查。
- 本机缺少 Why3 与 Z3/CVC5/Alt-Ergo，`moon prove` 未成功执行；所有引理、前置/后置条件、`proof_assert` 与循环 `proof_invariant` 义务仍为待求解器证明目标；`rejection_sample_model` 为显式 `proof_axiomatized: true` trusted surface。
- IEEE-754 浮点、区间包含、统计诊断、混合精度与沙箱隔离/配额强制不在整数骨架形式化范围内。
- 区间证书为工程区间传播，不是统计收敛证明；R-hat/ESS/MCSE 是点估计；外部参考对拍为固定 fixture 的参考实现验证；混合精度低精度模式为确定性软件模拟，不是硬件 f16/f32 认证。
- 沙箱为接口原型与顺序降级后端，不提供操作系统级安全隔离、真实 Wasm 宿主或资源配额/权限强制。
- 性能基准的计时结果与机器、后端、编译选项及系统负载相关，仅作参考，不是生产性能或统计收敛保证；计时不写入单元测试断言。

详细边界与复现命令见 [docs/verification-boundary.md](verification-boundary.md)，架构说明见 [docs/architecture.md](architecture.md)。
