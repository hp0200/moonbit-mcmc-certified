# Changelog

## 0.2.1

本补丁版本基于 `0.2.0`，使 mooncakes 包包含新版 MoonBit 编译器兼容修复，并同步文档与版本元数据。

### 新增与变更

- **编译器兼容（E0102 / `pub_struct_all_private`）**：清理 23 处字段全为 `priv` 的 `pub struct` 不透明公开类型，按新规则移除冗余 `pub` 与字段 `priv`，改为 `struct` 抽象声明；`pkg.generated.mbti` 同步为 `type` 导出，公开类型、构造函数与方法均保留。
- **文档与证据映射**：纳入 `docs/DEVELOPMENT_RETROSPECTIVE.md`、`docs/ACCEPTANCE_EVIDENCE.md`；README 文档导航补充两份新文档及 `tools/parity_check` 仅支持 `native` / `wasm`、`moon prove` 需外部 SMT solver（Z3/CVC5/Alt-Ergo 至少之一；`moonc` 内置 Why3 runtime）的说明；修正 `docs/architecture.md` 混合精度外部对拍措辞与 `docs/verification-boundary.md` CI 状态说明。
- **版本同步**：`moon.mod`、根包 `version()`、根测试、README 徽章/元信息、`docs/RELEASE_NOTES.md` 与当前基线文档统一为 `0.2.1`；历史 `0.2.0` 发布记录保留。
- **兼容性**：不改变公开 API 语义、chain 序列化格式、既有 golden 哈希、业务逻辑、既有测试断言或 CI 配置；未执行 `moon publish`。
- **验收证据补强（Issue #19，版本保持 0.2.1）**：安装 ArviZ 1.4.0，`tools/gen_reference.py` 实际使用 SciPy 1.18.1（detmath 参考）与 ArviZ split R-hat 参考并重新生成 fixture/嵌入快照；更新 `parity/` 对拍逻辑与测试；通过 winget 安装 Z3 5.1.0，真实运行 `moon prove proof --output-json` 并保存 `docs/proof-output.json`（当前 proof lowering E4207 失败，无目标被证明，`rejection_sample_model` 保持 trusted surface）；同步修正旧基线引用、README phantom `.mbti` 处理说明与 sandbox/proof 最小检查命令。

### 验证与测试

- 测试总数保持 **70**；默认与 `wasm` / `wasm-gc` / `js` 后端本地复验通过，`native` 与 `scripts/verify.ps1` 保留手动复验命令；四后端基线保持 70 passed / 0 failed。
- `moon fmt --check`、`moon check --deny-warn` 通过；GitHub Actions `stable-check` 3 OS × 4 后端矩阵通过（含新版编译器 E0102 检查）。
- 既有 chain 序列化格式、公开 API 语义与 golden 哈希保持不变。
- 外部参考对拍：`moon run tools/parity_check -- tools/reference_fixture.json` 真实输出 `status=passed`、`exact=73/73`、`tolerance=74/74`、`failures=0`；ArviZ bulk ESS/mean MCSE 因估计器不同仅作信息性记录。
- 形式化验证：Z3 5.1.0 下 `moon prove proof --output-json` 真实退出码 1、20 条 E4207 lowering 诊断，输出保存为 `docs/proof-output.json`；未产生已证明目标。

### 诚实边界

- 本次补丁不新增形式化证明完成结果、真实沙箱隔离或硬件低精度能力；`proof/` `.mbtp` 仍仅通过 `moon check`，`moon prove` 已真实运行但当前 proof lowering 报 E4207 失败，`rejection_sample_model` 为显式 trusted surface；外部参考对拍仅覆盖固定 fixture（SciPy 用于 detmath、ArviZ split R-hat 参考；ArviZ bulk ESS/mean MCSE 仅信息性），未做系统级对拍；`sandbox` 仅为接口原型；混合精度为软件模拟；benchmark 计时仅参考。

## 0.2.0

本版本汇总 PR-01..PR-06 的功能、测试与验证边界收尾，并同步 README、版本号与仓库配置。

### 新增与变更

- **区间认证诊断（PR-01 / Issue #1）**：新增 `diag.diagnose_certified`、`CertifiedDiagnosticReport`、`ParameterCertificate`、三态证书（`Proven` / `Undecidable` / `Failed`）、ESS 保守界、证书规范序列化（`CERT` v1）与哈希。
- **非对称提议 MH（PR-02 / Issue #3）**：新增 `AsymmetricProposalStrategy`、`AsymmetricRandomWalkProposal` 与 `run_mh_asymmetric`，显式计算前向/反向提议对数密度比，并加入跨后端 golden 回归。
- **混合精度与误差传播实验套件（PR-03 / Issue #5）**：新增 `PrecisionMode`（`f64` / 软件模拟 `sim_f32` / `sim_f16`）、`MixedPrecisionConfig`、`MixedPrecisionRecord`、`MPX1` 规范文本序列化与固定 6 配置套件。
- **Python/NumPy 参考对拍（PR-04 / Issue #7）**：新增 `tools/gen_reference.py`、`tools/reference_fixture.json`、`parity/` 包与 `tools/parity_check` CLI，支持精确/容差分类、缺失 fixture 显式 `skipped` 与损坏输入拒绝。
- **Wasm/Agent 沙箱执行接口原型（PR-05 / Issue #9）**：新增 `sandbox/` 包，包含 `SandboxConfig`、能力/配额声明、请求/结果、`AUD1` 审计日志、显式错误、`SandboxBackend` 开放 trait 与确定性顺序降级后端 `InProcessBackend`。
- **整数骨架形式化验证规格（PR-06 / Issue #11）**：新增 `proof/` 包（`proof_enabled = true`）、`integer_spec.mbtp`、带 `proof_*` 契约的整数模型与 3 个桥接测试；`moon check --deny-warn` 通过类型/语法检查，`rejection_sample_model` 显式标记 `proof_axiomatized: true` trusted surface。
- **文档与发布收尾（PR-07 / Issue #13）**：README 增加 CI 与 mooncakes 徽章及元信息行，同步 proof 模块、测试数 70 与边界口径；新增本 `CHANGELOG.md`；版本号统一为 `0.2.0`；`.gitignore` 去除重复 `target` 项并加入 `.openseek/`。
- **性能基准与发布说明（0.2.0 基线补充）**：新增 `bench/` 跨后端混合精度基准入口（复用 `experiment` 固定 6 配置套件）、`docs/BENCHMARK.md` 参考计时与边界说明、`docs/RELEASE_NOTES.md`；README 补充性能基准章节与运行命令；版本号保持 `0.2.0`，未改公开 API、chain 格式、既有 golden 哈希或 CI 工作流。
- **文档、开发复盘与证据映射补充（Issue #16）**：新增 `docs/DEVELOPMENT_RETROSPECTIVE.md` 与 `docs/ACCEPTANCE_EVIDENCE.md`；README 文档导航加入两份新文档并注明 `tools/parity_check` 仅支持 `native` / `wasm`、`moon prove` 需手动安装 Why3 + Z3/CVC5/Alt-Ergo；修正 `docs/architecture.md` 混合精度外部对拍措辞与 `docs/verification-boundary.md` CI 状态说明；确认本地 `v0.2.0` tag 可见并清理远端残留旧分支。版本号保持 `0.2.0`，未改业务代码、公开 API、chain 序列化格式、既有 golden 哈希或 CI 工作流。

### 验证与测试

- 测试总数为 **70**（原有 67 + 3 个 `proof` 整数骨架模型桥接测试）。
- 在本机 Windows x64 + MSVC `14.44.35207` 环境下，`moon fmt --check`、`moon check --deny-warn` 与 `pwsh -File .\scripts\verify.ps1` 通过；wasm / wasm-gc / js / native 四后端均为 **70 passed / 0 failed**。
- 固定 fixture 外部对拍结果为 `status=passed`，`exact=73/73`、`tolerance=52/52`、`failures=0`。
- 跨后端性能基准参考结果见 `docs/BENCHMARK.md`（本次记录 wasm / wasm-gc / js 参考计时，native 需在激活 MSVC 后手动运行 `moon run --release --target native bench`；计时仅作参考，不进入测试断言）。
- 既有 chain 序列化格式、公开 API 语义与 golden 哈希保持不变。

### 诚实边界

- 当前没有机器检查的形式化证明产物；`proof/` 的 `.mbtp` 规格与 `.mbt` 契约仅通过 `moon check --deny-warn` 的类型/语法检查。
- 本机缺少 Why3 与 Z3/CVC5/Alt-Ergo，`moon prove` 未成功执行；所有引理、前置/后置条件、`proof_assert` 与循环 `proof_invariant` 义务仍为待求解器证明目标，不宣称任何目标已证明。
- `rejection_sample_model` 为显式 `proof_axiomatized: true` trusted surface；IEEE-754 浮点、区间包含、统计诊断、混合精度与沙箱隔离/配额强制不在本次形式化范围内。
- 区间证书为工程区间传播，不是统计收敛证明；外部参考对拍为固定 fixture 的参考实现验证，不是机器检查证明；混合精度低精度模式为确定性软件模拟，不是硬件 f16/f32 认证；沙箱为接口原型与顺序降级后端，不提供操作系统级安全隔离或资源配额强制。
