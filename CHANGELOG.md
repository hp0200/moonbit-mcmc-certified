# Changelog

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
