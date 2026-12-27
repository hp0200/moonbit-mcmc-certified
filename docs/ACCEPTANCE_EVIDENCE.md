# 12 月计划验收证据映射（Acceptance Evidence）

本文档将 12 月计划的 7 个项目逐项映射到实现文件、测试、运行命令与当前实测结果，并显式标注降级、原型范围或未完成边界。所有“实测结果”均来自仓库当前 `v0.2.2` 基线的真实运行记录、测试断言或 GitHub Actions 结果；未运行的 native 测试、SMT 证明或外部工具结果不作为已通过证据。

相关文档：[architecture.md](architecture.md)、[verification-boundary.md](verification-boundary.md)、[DEVELOPMENT_RETROSPECTIVE.md](DEVELOPMENT_RETROSPECTIVE.md)、[BENCHMARK.md](BENCHMARK.md)。

## 1. 总览

| # | 12 月计划项 | 当前状态 | 结论摘要 |
| --- | --- | --- | --- |
| 1 | 区间认证诊断 | 已实现（工程区间） | `diagnose_certified` 输出 `Proven` / `Undecidable` / `Failed` 三态证书、ESS 保守界、`CERT` v1 序列化与哈希；原 `diagnose` 保持兼容 |
| 2 | 混合精度与跨后端误差传播实验 | 已实现（软件模拟） | 固定 6 配置套件、`MPX1` 规范文本、精度变化可观测与区间覆盖标记；低精度为软件模拟而非硬件认证 |
| 3 | 外部参考实现对拍 | 已实现（固定 fixture + SciPy/ArviZ 补强） | Python/NumPy/SciPy 固定 fixture 与 ArviZ split R-hat 对拍通过：`exact=73/73`、`tolerance=74/74`、`failures=0`；ArviZ bulk ESS/mean MCSE 仅信息性记录；非 Stan/ArviZ 系统级对拍 |
| 4 | 扩展采样核变体 | 已实现（非对称提议 MH） | 非对称提议接口、密度比接受率与具体非对称随机游走提议；固定配置四后端 golden 回归；非任意提议收敛证明 |
| 5 | 最小 Wasm 沙箱执行接口原型 | 已实现原型 | `sandbox` 配置/能力/配额声明、`SBX1` / `AUD1`、可替换 `SandboxBackend`、确定性顺序降级后端；非真实隔离或配额强制 |
| 6 | 整数骨架不变量与验证边界 | 9 个 VC 已证明（Z3 5.1.0） | `.mbtp` + `.mbt` 契约通过 `moon check`，3 个桥接测试通过；E4207 lowering 已修复；直接 `moonc-prove -prove-whyml`（内置 Why3 runtime + Z3 5.1.0）report `valid=9` / `invalid=0` / `unknown=0` / `failure=0`；Windows 上 `moon prove` CLI wrapper 因 `\\?\` 路径规范化报 `harness_error`；4 个 `proof_axiomatized: true` trusted surface；真实输出见 `docs/proof-output.json` |
| 7 | 四后端测试持续全绿、补测试并同步文档 | 已实现 | 测试总数 70；`wasm` / `wasm-gc` / `js` / `native` 四后端基线 70 passed / 0 failed；GitHub Actions `stable-check` 已实际成功；README/边界文档已同步 |

## 2. 逐项证据

### 2.1 区间认证诊断与三态证书

- **实现文件**
  - `diag/certificate.mbt`：`diagnose_certified`、`CertifiedDiagnosticReport`、`ParameterCertificate`、`CertificateStatus` / `CertificateReason`、ESS 保守分支、`CERT` v1 序列化、`bitwise_equal` 与哈希。
  - `diag/diag.mbt`：原 `diagnose` / `DiagnosticReport` 点估计与启发式状态，保持兼容。
  - `detmath/detmath.mbt`：`Interval` 外扩算术、`next_up` / `next_down`、工程误差界。
- **测试**
  - `diag/certificate_test.mbt`（8 项）：IID 链 `Proven`、链间偏移 `Failed`、低 ESS 区间反驳、ESS pair 跨零保守界、样本不足、非有限/退化输入、最差参数状态、序列化/哈希确定性。
  - `diag/certificate_wbtest.mbt`（1 项）：阈值分类边界与保守分支。
  - `diag/diag_test.mbt`（6 项）：原诊断状态与报告哈希/逐位比较回归。
  - `diag` 包合计 15 项测试。
- **运行命令**
  ```powershell
  moon test --deny-warn
  moon test --target wasm --deny-warn
  moon test --target wasm-gc --deny-warn
  moon test --target js --deny-warn
  ```
- **当前实测结果**
  - `diag` 15 项测试全部通过，整体基线 70 passed / 0 failed。
  - 证书 golden 哈希：IID 链 `8333613478096410587`；交替 ±1 保守 ESS 链 `5908222938292943109`（跨后端一致）。
  - 原 `diagnose` / `DiagnosticReport` 语义与既有实验诊断哈希（如 `7566172569417617052`、`5110848853310869545`）保持不变。
- **边界**
  - 证书是 `detmath::Interval` 工程区间传播分类，不是机器检查的 IEEE-754 舍入证明或统计收敛证明；`Proven` / `Failed` / `Undecidable` 不构成收敛、发散或假设检验结论。

### 2.2 混合精度与跨后端误差传播实验

- **实现文件**
  - `experiment/mixed_precision.mbt`：`PrecisionMode`（`f64` / `sim_f32` / `sim_f16`）、纯 MoonBit 整数位操作舍入模拟、`MixedPrecisionRecord`、`MPX1` 规范文本序列化/解析、覆盖关系计算、固定 6 配置套件。
  - `cmd/main/main.mbt`：`moon run cmd/main -- experiment` 入口；默认 `moon run cmd/main` 保持兼容。
  - `bench/main.mbt`：复用同一 6 配置套件输出确定性字段与墙钟耗时。
- **测试**
  - `experiment/mixed_precision_test.mbt`（6 项）：量化确定性与特殊值（±0、极小值、NaN/Inf）、覆盖辅助函数、f64 基线对齐、记录可复现与文本稳定、序列化往返/损坏拒绝、6 配置 golden 与精度差异可观测。
  - `experiment/experiment_test.mbt`（6 项）：既有 Gaussian/Ising 实验、golden、序列化、非法配置与非对称 MH golden；`experiment` 包合计 12 项测试。
- **运行命令**
  ```powershell
  moon run cmd/main -- experiment
  moon run --release --target wasm bench
  moon test --deny-warn
  ```
- **当前实测结果**
  - `moon run cmd/main -- experiment` 输出 6 条 `MPX1` 记录，连续运行确定性字段一致。
  - 基线 `f64` 与既有实验一致，例如 Gaussian `f64` 链哈希 `3271762360128511071`、诊断哈希 `16021490037239663410`；`sim_f16` 链哈希 `3084304418068579363`，精度变化可观测。
  - 6 配置 goldens 均在测试中硬编码校验，四后端基线一致。
- **边界与降级**
  - `sim_f32` / `sim_f16` 是确定性软件模拟，不是硬件 f16/f32 认证；区间界来自工程区间，覆盖标记不构成统计收敛证明。
  - `bench/` 墙钟计时仅作参考，不写入单元测试断言，不代表生产性能承诺（详见 [BENCHMARK.md](BENCHMARK.md)）。

### 2.3 外部参考实现对拍

- **实现文件**
  - `tools/gen_reference.py`：生成固定 JSON fixture 与测试用嵌入快照；必需路径只依赖 Python 标准库，SciPy / NumPy / ArviZ 为可选增强路径并在运行时检测、记录版本；当前环境实际使用 SciPy 1.18.1（detmath 参考）与 ArviZ 1.4.0（split R-hat 参考），缺失依赖时降级并标注，不伪造结果。
  - `tools/reference_fixture.json`：当前实际生成的样本 fixture。
  - `parity/parity.mbt`、`parity/parity_test.mbt`、`parity/reference_fixture_data_test.mbt`：MoonBit 侧精确/容差比较、差异报告、缺失 fixture 显式 `skipped`、损坏/不支持 fixture 拒绝。
  - `tools/parity_check/main.mbt`、`tools/parity_check/moon.pkg`：对拍 CLI；`supported_targets = "+native+wasm"`，仅支持 `native` / `wasm` 目标。
- **测试**
  - `parity/parity_test.mbt`（3 项）：fixture 通过、缺失 fixture 显式 skipped、损坏或不支持 fixture 拒绝。
  - MoonBit 测试只读取已提交嵌入快照，不启动 Python 子进程，因此 `wasm` / `wasm-gc` / `js` 均可运行。
- **运行命令**
  ```powershell
  # 可选：重新生成 fixture（需要 Python 环境；本机使用 NumPy 2.5.4 / SciPy 1.18.1 / ArviZ 1.4.0）
  python tools/gen_reference.py --output tools/reference_fixture.json

  # MoonBit 侧 CLI 对拍（仅 native / wasm 目标支持）
  moon run tools/parity_check -- tools/reference_fixture.json

  # 测试（读取已提交嵌入快照）
  moon test --deny-warn
  moon test --target wasm-gc --deny-warn
  moon test --target js --deny-warn
  ```
- **当前实测结果**
  - 实际生成环境：Python 3.12.0、NumPy 2.5.4、SciPy 1.18.1、ArviZ 1.4.0（`python -m pip install arviz` 安装）；`reference_backends=stdlib,numpy,scipy,arviz`、`diagnostics_backends=stdlib,numpy,arviz`、`detmath_backends=math,numpy,scipy`。
  - 实际对拍结果：`status=passed`、`exact=73/73`、`tolerance=74/74`、`failures=0`，`max_abs_error=4.440892098500626e-16`、`max_rel_error=1.2985370998879047e-13`。
  - 覆盖范围：SplitMix64 / xoshiro256** 固定输入与哈希、`uniform_open01` / `next_below(17)`、20 组 `det_exp` / `det_log` / `det_sqrt`（Python math/NumPy/SciPy 参考）、11 个 detmath 特殊值归类、5 个 Chains fixture 的规范字节/链哈希与诊断参考，以及主 fixture 的 ArviZ split R-hat 参考。
  - `parity` 3 项测试通过。
- **边界与降级**
  - 固定 fixture 对拍已完成；SciPy 1.18.1 实际用于 detmath 参考（`scipy.special.expm1`、`scipy.special.xlogy`、`scipy.linalg.sqrtm`），ArviZ 1.4.0 实际用于 `arviz.rhat(..., method="split")` split R-hat 参考；ArviZ bulk ESS/mean MCSE 与项目 Geyer ESS/MCSE 估计器定义不同，仅作信息性记录，不冒充等价公式，未伪造输出。
  - 当前外部对拍仅覆盖固定 fixture，不是 Stan / ArviZ / coda / MCMCChains.jl 等系统级对拍，也不是机器检查证明。
  - 容差是 fixture 中显式声明的跨实现比较阈值，不是形式化误差界；缺失 fixture 返回 `skipped`，损坏 fixture 返回 `invalid`，均不得当作通过。

### 2.4 扩展采样核变体：非对称提议 MH

- **实现文件**
  - `kernel/asymmetric.mbt`：`AsymmetricProposalStrategy`（`propose` / `log_q` / `validate`）、`run_mh_asymmetric`、`AsymmetricRandomWalkProposal(dim, left_scale, right_scale)`、密度比修正接受率、`KernelErrorInvalidProposalDensity`。
  - `kernel/kernel.mbt`、`kernel/moon.pkg`：原对称 MH / Gibbs 接口保持兼容；`kernel` 仍只依赖 `rng` / `detmath` / `chain`。
  - `experiment/experiment_test.mbt`：非对称 MH 固定配置跨后端 golden 测试。
- **测试**
  - `kernel/asymmetric_test.mbt`（5 项）：解析前向/反向 `log_q`、复现性与 2D Gaussian 混合、接受/拒绝与密度比修正、signed-zero 边界初始状态、非法输入/提议密度错误路径。
  - `kernel/asymmetric_wbtest.mbt`（1 项）：接受率辅助函数与特殊值。
  - `kernel/asymmetric_test.mbt` 与原 `kernel/kernel_test.mbt`（3 项）合计 `kernel` 9 项测试；另有 `experiment` 包 1 项非对称 MH golden。
- **运行命令**
  ```powershell
  moon test --deny-warn
  moon test --target wasm --deny-warn
  moon test --target wasm-gc --deny-warn
  moon test --target js --deny-warn
  ```
- **当前实测结果**
  - 非对称 MH 固定配置：2D Gaussian、`AsymmetricRandomWalkProposal(2, 1.0, 1.3)`、seed=2028、8 chains、4000 steps、burn-in 500；状态 `trusted`，链哈希 `9291129376794550844`，诊断哈希 `6725679070547777551`，四后端基线一致。
  - `kernel` 9 项测试通过，原对称 MH / Gibbs 测试与既有 golden 哈希未回归。
- **边界**
  - 当前仅覆盖具体非对称均匀随机游走提议与固定配置，不代表任意非对称提议的归一化、详细平衡、收敛或遍历性证明；未实现 slice sampling 等额外采样器。

### 2.5 最小 Wasm 沙箱执行接口原型

- **实现文件**
  - `sandbox/types.mbt`：`SandboxConfig`、`SandboxModel`、`SandboxQuota`、`SandboxCapabilities`、`SandboxRequest`、`SandboxResult`、`SandboxAuditLog`、`SandboxFailure`、`SandboxError`。
  - `sandbox/serialize.mbt`：`SBX1` 配置文本与 `AUD1` 审计日志规范序列化/解析及 FNV-1a 哈希。
  - `sandbox/backend.mbt`：开放 trait `SandboxBackend`、`execute_sandbox`、确定性顺序降级后端 `InProcessBackend`。
  - `experiment/experiment.mbt`、`diag/certificate.mbt`：原型后端复用的 Gaussian MH 与区间证书路径，未修改其公开语义。
- **测试**
  - `sandbox/sandbox_test.mbt`（5 项）：与直接 Gaussian 实验逐位一致、`SBX1` 往返与损坏拒绝、非法配置/维度/精度/请求/缺失后端/内核错误显式失败、`AUD1` 审计字段与哈希确定性、可替换 `SandboxBackend` 钩子。
- **运行命令**
  ```powershell
  moon test --deny-warn
  moon test --target wasm --deny-warn
  moon test --target wasm-gc --deny-warn
  moon test --target js --deny-warn
  ```
- **当前实测结果**
  - `sandbox` 5 项测试通过。
  - 固定降级配置（seed=2024、4 chains、250 steps、burn-in 50）经 `InProcessBackend` 输出的链哈希 `3271762360128511071`、诊断哈希 `16021490037239663410` 与直接调用逐位一致；证书逐位比较一致。
  - `sim_f32` / `sim_f16` 在当前原型后端显式返回 `unsupported_precision`。
- **边界**
  - 当前仅为最小接口原型与确定性顺序降级后端；不启动真实 Wasm 组件/宿主运行时，不提供操作系统级安全隔离；配额与能力字段仅为声明元数据，不强制资源上限或文件系统/网络/模块权限；审计日志不含认证加密或签名。

### 2.6 整数骨架不变量测试与验证边界

- **实现文件**
  - `proof/moon.pkg`：`proof_enabled = true`，主包零运行依赖，桥接测试依赖 `chain` / `experiment` / `rng` / `sandbox`。
  - `proof/integer_spec.mbtp`：`Chains` 索引/偏移边界、序列化维度与 payload 长度、`next_below` 前置/后置条件、`SandboxConfig` 正向约束等谓词、模型函数与引理；`serialized_payload_bytes_post` / `serialized_length_invariant` / `next_below_value_accepted` 已弱化为 lowering 可接受谓词（移除不支持的 Int32→Int64、UInt64 转换与模运算；精确 payload 乘积等式不在求解器契约内）。
  - `proof/integer_model.mbt`：带 `proof_require` / `proof_ensure` / `proof_assert` / `proof_invariant` / `proof_axiomatized` / `proof_reasoning` 契约的整数骨架模型；`serialized_payload_bytes_model`、`dimensions_positive_loop_model`、`serialized_length_valid_model` 与 `rejection_sample_model` 显式 `proof_axiomatized: true` trusted surface。
  - `proof/integer_model_test.mbt`：固定样例桥接测试。
- **测试**
  - `proof/integer_model_test.mbt`（3 项）：Chains 偏移与序列化布局、`next_below` 范围、`SandboxConfig` 正向不变量与现有实现一致。
- **运行命令**
  ```powershell
  # 规格/契约类型与语法检查（本机已通过）
  moon check --deny-warn
  moon test -p proof --deny-warn

  # moon prove CLI（E4207 已消除；本机 Windows harness anomaly mkdir "\\\\?"，report harness_error）
  moon prove proof --output-json

  # 直接调用同一 emit + prove 两步（相对路径、Z3 5.1.0 在 PATH）
  $moonHome = if ($env:MOON_HOME) { $env:MOON_HOME } else { "$env:USERPROFILE\.moon" }
  & "$moonHome\bin\moonc-prove.exe" ./proof/integer_model.mbt ./proof/integer_spec.mbtp -whyml-output-path ./_build/verif/proof/pkg_6_hp0200_28_moonbit_x2dmcmc_x2dcertified_5_proof.mlw -emit-only -pkg hp0200/moonbit-mcmc-certified/proof -pkg-type library -i "$moonHome/lib/core/_build/wasm/release/bundle/builtin/builtin.mi:moonbitlang/core/builtin" -i "$moonHome/lib/core/_build/wasm/release/bundle/prelude/prelude.mi:prelude" -pkg-sources hp0200/moonbit-mcmc-certified/proof:./proof -workspace-path . -all-pkgs ./_build/wasm/debug/prove/all_pkgs.json
  & "$moonHome\bin\moonc-prove.exe" -prove-whyml ./_build/verif/proof/pkg_6_hp0200_28_moonbit_x2dmcmc_x2dcertified_5_proof.mlw -proof-report-output-path ./_build/verif/proof/proof.proof.json -why3-config ./_build/verif/why3.conf -why3-loadpath "$moonHome\lib\prelude_proof"
  ```
- **当前实测结果**
  - `.mbtp` 与 `.mbt` 契约通过 `moon check --deny-warn`；`proof` 3 项桥接测试通过，整体基线 70 passed / 0 failed。
  - E4207 lowering 错误已修复：为 3 个含 lowering 不支持构造的模型函数添加 `proof_axiomatized: true` + `proof_reasoning`，并弱化 3 个 logic 谓词；`moon prove proof --output-json` 现在 stdout 为空（`contains_e4207=false`），`.mlw`/`.mi` 正常生成。
  - 已通过 winget 安装 Microsoft.Z3 `5.1.0`；`moon prove proof --output-json` 在本机 Windows 退出码 `1`，stderr `anomaly: Unix.Unix_error(Unix.EINVAL, "mkdir", "\\\\?")`，report `{"result":"harness_error",...}`（moon CLI 将路径规范化为 `\\?\` 的 Windows harness 缺陷，发生在调用求解器之前，不是证明失败）。
  - 直接调用 `moonc-prove -emit-only`（退出 0）与 `moonc-prove -prove-whyml`（退出 0，Z3 5.1.0 在 PATH、`_build/verif/why3.conf` 配置 Z3）得到 report `result=success`、`valid=9`、`invalid=0`、`timeout=0`、`oom=0`、`step_limit=0`、`unknown=0`、`failure=0`；9 个已证明目标为 `chain_offset_nonnegative'vc`、`chain_offset_below_total'vc`、`next_below_result_range_lemma'vc`、`chain_offset_model'vc`、`serialized_dimensions_valid_model'vc`、`next_below_range_model'vc`、`sandbox_dimension_valid_model'vc`、`sandbox_quota_valid_model'vc`、`sandbox_config_valid_model'vc`。
  - Negative control：将 `why3.conf` 中 Z3 路径改为不存在路径后退出 1，report `proof_failure`、`failure=39`，首条失败为 `Failure(no prover available)`；确认成功运行实际调用了 Z3 5.1.0。所有命令、stdout/stderr、report 与目标列表真实保存在 `docs/proof-output.json`；仓库不提交 `.mlw`/Why3 session 构建产物。
- **边界与未完成项**
  - 9 个可 lowering 验证条件已由 Z3 5.1.0 经 `moonc-prove -prove-whyml` 证明通过（`unknown=0`、`invalid=0`、`failure=0`）；`moon prove` CLI 在 Windows 上仍需规避/修复 harness 的 `\\?\` 路径异常。
  - Trusted surface（4 个，`proof_axiomatized: true`，未声称已证明）：`rejection_sample_model`、`serialized_payload_bytes_model`、`dimensions_positive_loop_model`、`serialized_length_valid_model`。后三者因 lowering 不支持 Int32→Int64 转换 / `FixedArray::from_array` 改为 trusted surface；`serialized_payload_bytes_post`、`serialized_length_invariant`、`next_below_value_accepted` 的弱化谓词不含精确 payload 乘积等式与 UInt64 模下界，这些精确语义仅由固定样例桥接测试覆盖。
  - 当前整数模型不建模运行时机器整数溢出、IEEE-754 浮点、区间包含、统计诊断、混合精度或沙箱隔离/配额强制；模型与运行时实现仅由固定样例桥接，不构成精化证明。

### 2.7 四后端测试、测试数增长与文档同步

- **实现/文档文件**
  - 测试文件位于 `rng/`、`detmath/`、`chain/`、`kernel/`、`diag/`、`experiment/`、`parity/`、`sandbox/`、`proof/` 与根包。
  - `.github/workflows/stable_check.yml`：3 OS × 4 后端矩阵，本轮未修改。
  - `scripts/verify.ps1`、`scripts/env.ps1`：本机格式、检查与四后端测试/Windows MSVC 环境脚本。
  - `README.md`、`README.mbt.md`（字节一致）、`docs/architecture.md`、`docs/verification-boundary.md`、`docs/DEVELOPMENT_RETROSPECTIVE.md`、`docs/ACCEPTANCE_EVIDENCE.md`、`docs/BENCHMARK.md`、`docs/RELEASE_NOTES.md`、`CHANGELOG.md`。
- **测试数与分布（当前基线 70）**
  - 根包 1、`rng` 7、`detmath` 10、`chain` 5、`kernel` 9、`diag` 15、`experiment` 12、`parity` 3、`sandbox` 5、`proof` 3；总计 **70**（相对初始 37 持续补充，原有测试保留）。
- **运行命令**
  ```powershell
  moon fmt --check
  moon check --deny-warn
  moon test --deny-warn
  moon test --target wasm --deny-warn
  moon test --target wasm-gc --deny-warn
  moon test --target js --deny-warn

  # Windows native 与统一脚本需手动激活 MSVC 后执行
  . .\scripts\env.ps1
  moon test --target native --deny-warn
  pwsh -File .\scripts\verify.ps1
  ```
- **当前实测结果**
  - 仓库当前 `v0.2.2` 基线记录：`moon fmt --check`、`moon check --deny-warn` 通过；`wasm` / `wasm-gc` / `js` / `native` 四后端均 **70 passed / 0 failed**（Windows x64 + MSVC `14.44.35207`，`scripts/verify.ps1` 通过）。
  - GitHub Actions `stable-check` 已在当前主线实际运行成功（3 OS × 4 后端矩阵；历史验证基线提交 `50d29c1`，v0.2.2 发布前最新 main 验证运行 `51953398876`）。
  - `README.md` 与 `README.mbt.md` 字节一致；文档导航已包含本文件与 [DEVELOPMENT_RETROSPECTIVE.md](DEVELOPMENT_RETROSPECTIVE.md)，并注明 `tools/parity_check` 仅支持 `native` / `wasm`、`moon prove` 需外部 SMT solver（`moonc` 内置 Why3 runtime）。
- **手动验证说明**
  - native 测试与 `pwsh -File .\scripts\verify.ps1` 保留给维护者在具备 MSVC 的 Windows 环境手动执行；本轮文档补充不修改业务代码、测试断言或 CI，不伪造新的 native 运行结果。

## 3. 降级、原型与未完成边界汇总

| 领域 | 已完成/可复核证据 | 降级、原型或未完成边界 |
| --- | --- | --- |
| 外部参考对拍 | Python/NumPy/SciPy 固定 fixture 与 ArviZ split R-hat 通过 `exact=73/73`、`tolerance=74/74`、`failures=0` | **ArviZ bulk ESS/mean MCSE 因估计器定义不同仅信息性记录；未做 Stan / coda / MCMCChains.jl 系统级对拍** |
| 形式化验证 | `.mbtp` 与契约通过 `moon check`；3 个桥接测试通过；E4207 已修复；Z3 5.1.0 经 `moonc-prove -prove-whyml` 证明 9 个 VC（`valid=9`、`unknown=0`、`invalid=0`、`failure=0`）；negative control 无 Z3 时 `failure=39`；4 个 `proof_axiomatized` trusted surface；真实输出见 `docs/proof-output.json` | **`moon prove` CLI 在 Windows 上因 `\\?\` 路径规范化报 `harness_error`**（非证明失败，直接两步可证）；精确 payload 乘积等式已弱化、仅桥接测试覆盖；浮点/区间/统计/沙箱隔离不在模型内 |
| 沙箱 | 配置/审计规范文本、显式错误、可替换后端钩子、与直接调用逐位一致 | **仅接口原型**；无真实 Wasm 宿主、无操作系统级隔离、无配额/权限强制、无签名审计 |
| 混合精度 | 固定 6 配置套件、`MPX1`、golden 哈希与精度差异可观测 | **软件模拟**，不是硬件 f16/f32 认证；覆盖关系不代表统计收敛 |
| 性能基准 | `bench/` 复用固定套件输出确定性字段与参考耗时 | **计时仅参考**，受机器/后端/负载影响，不写入测试断言 |
| 诊断与证书 | 点估计、三态工程区间证书、保守 ESS 与 golden 回归 | 启发式阈值/工程区间，**不是统计收敛证明或机器检查证明** |
| CLI 目标限制 | `parity` 包测试读取嵌入快照可在 `wasm` / `wasm-gc` / `js` 运行；`moon test -p sandbox/proof --deny-warn` 可作最小检查 | `tools/parity_check` 仅支持 `native` / `wasm`；`moon prove` 需外部 SMT solver（`moonc` 内置 Why3 runtime；Z3 5.1.0 已安装；Windows CLI wrapper 当前有 `\\?\` harness 异常，直接 `moonc-prove -prove-whyml` 两步可完成证明） |

## 4. 复现命令速查

```powershell
# 格式、检查与三后端（默认 wasm + wasm-gc + js）
moon fmt --check
moon check --deny-warn
moon test --deny-warn
moon test --target wasm --deny-warn
moon test --target wasm-gc --deny-warn
moon test --target js --deny-warn

# 端到端演示与混合精度套件
moon run cmd/main
moon run cmd/main -- experiment

# 外部参考对拍（CLI 仅 native / wasm 目标）
python tools/gen_reference.py --output tools/reference_fixture.json
moon run tools/parity_check -- tools/reference_fixture.json

# 性能基准（计时仅参考，不进入测试断言）
moon run --release --target wasm bench
moon run --release --target wasm-gc bench
moon run --release --target js bench

# Windows 手动验证：native 与统一脚本
. .\scripts\env.ps1
moon test --target native --deny-warn
pwsh -File .\scripts\verify.ps1
moon run --release --target native bench

# 已安装 Z3 5.1.0；moonc 内置 Why3 runtime。真实运行结果见 docs/proof-output.json
# E4207 已消除；Windows 上 moon prove wrapper 报 harness anomaly（mkdir "\\\\?"），直接 moonc-prove 两步得到 valid=9
moon prove proof --output-json
```
