# 验证边界（Verification Boundary）

本文档明确区分三类陈述：**已证明（formally proven）**、**已测试（tested）**、**未覆盖（not covered / planned）**。项目名中的 `certified` 表示研究方向与验证纪律，不代表 M0 已具备机器检查的统计或数值证书。

## 1. 已证明（Formally Proven）

**当前 M0：`proof/` 整数骨架中由 lowering 生成的 9 个验证条件已由 Z3 5.1.0 经 `moonc-prove -prove-whyml`（`moonc` 内置 Why3 runtime）证明通过。**

- 已证明目标（Why3 report：`valid=9, invalid=0, timeout=0, oom=0, step_limit=0, unknown=0, failure=0`）：`chain_offset_nonnegative'vc`、`chain_offset_below_total'vc`、`next_below_result_range_lemma'vc`、`chain_offset_model'vc`、`serialized_dimensions_valid_model'vc`、`next_below_range_model'vc`、`sandbox_dimension_valid_model'vc`、`sandbox_quota_valid_model'vc`、`sandbox_config_valid_model'vc`。真实命令、退出码与输出见 `docs/proof-output.json`。
- 说明：`moon prove proof --output-json` 的 E4207 lowering 错误已修复（stdout 无诊断、`.mlw`/`.mi` 正常生成），但本机 Windows 上 `moon` CLI wrapper 在调用求解器前因将路径规范化为 `\\?\` 而报 harness anomaly `mkdir "\\\\?"`（退出码 1、`harness_error`）；直接调用同一 `moonc-prove -emit-only` + `moonc-prove -prove-whyml` 两步（相对路径）成功得到上述 9 个证明。缺少 Z3 的 negative control 报告 `failure=39` / `no prover available`，确认成功运行确实调用了 Z3 5.1.0。
- Trusted surface（`proof_axiomatized: true`，未声称已证明）：`rejection_sample_model`、`serialized_payload_bytes_model`、`dimensions_positive_loop_model`、`serialized_length_valid_model`。其中后三者因当前 lowering 不支持 Int32→Int64 转换与 `FixedArray::from_array` 改为显式 trusted surface；`serialized_payload_bytes_post` / `serialized_length_invariant` / `next_below_value_accepted` 已弱化为 lowering 可接受的谓词，精确 payload 乘积等式仅由运行时桥接测试覆盖，不构成精化证明。
- `detmath` 中的 `ApproxError` 与 `Interval` 是**工程误差界与外扩区间运算**，不是经证明助手验证的舍入误差定理。
- `diag` 中的 R-hat / ESS / MCSE 是有限样本点估计，不构成“链已收敛”或“后验统计量误差有保证”的数学证明。
- 跨后端 bit-exact 由测试与 golden 哈希验证，不是对任意编译器/硬件组合的证明。
- `detmath` 中的 `ApproxError` 与 `Interval` 是**工程误差界与外扩区间运算**，不是经证明助手验证的舍入误差定理。
- `diag` 中的 R-hat / ESS / MCSE 是有限样本点估计，不构成“链已收敛”或“后验统计量误差有保证”的数学证明。
- 跨后端 bit-exact 由测试与 golden 哈希验证，不是对任意编译器/硬件组合的证明。

## 2. 已测试（Tested）

以下内容已在本机实际运行命令验证。测试环境：

- OS：Windows 11（NT 10.0.26200.0），x64
- Shell：PowerShell 7
- MoonBit：`0.1.20261218`（`moonc v1.0.0-rc3+59b6157b9`）
- C 工具链：MSVC `14.44.35207` + Windows SDK `10.0.26100.0`
- Git：`2.56.0`
- Python：3.12.0；NumPy 2.5.4；SciPy 1.18.1；ArviZ 1.4.0（通过 pip 安装）
- 求解器与证明工具：Z3 5.1.0（winget 安装）；opam 2.6.1（winget 安装）；moonc 内置 Why3 runtime，PATH 中没有外部 `why3.exe`

### 2.1 实际验证命令与结果

| 命令 | 结果 |
| --- | --- |
| `moon fmt --check` | 通过 |
| `moon check --deny-warn` | 通过（0 警告） |
| `moon test --deny-warn` | **70 passed / 0 failed** |
| `moon test --target wasm --deny-warn` | **70 passed / 0 failed** |
| `moon test --target wasm-gc --deny-warn` | **70 passed / 0 failed** |
| `moon test --target js --deny-warn` | **70 passed / 0 failed** |
| `moon test --target native --deny-warn`（经 `scripts/env.ps1` 激活 MSVC） | **70 passed / 0 failed**（Windows x64 + MSVC `14.44.35207`） |
| `moon prove proof --output-json`（Z3 5.1.0 在 PATH） | 退出 1：E4207 已消除（stdout 为空），Windows harness anomaly `mkdir "\\\\?"`（report `harness_error`；lowering 正常生成 `.mlw`/`.mi`） |
| `moonc-prove -prove-whyml`（直接两步、相对路径、Z3 5.1.0） | 退出 0：`valid=9` / `invalid=0` / `timeout=0` / `oom=0` / `step_limit=0` / `unknown=0` / `failure=0`（真实输出见 `docs/proof-output.json`） |

说明：原有 67 个测试保留；新增 3 个 `proof` 整数骨架模型桥接测试；wasm / wasm-gc / js / native 四后端与 `pwsh -File .\scripts\verify.ps1` 实测 70 passed / 0 failed（Windows x64 + MSVC `14.44.35207`）；`moon fmt --check`、`moon check --deny-warn` 通过。

### 2.2 分模块测试覆盖

| 模块 | 已验证行为 |
| --- | --- |
| `rng` | SplitMix64 参考向量；xoshiro256** 固定种子输出；状态序列化/恢复/clone；输出哈希；拒绝非法状态；跨后端哈希一致 |
| `detmath` | `det_exp` / `det_log` / `det_sqrt` 参考值精度；特殊值策略；有限性分类；`ApproxError` 判定；`Interval` 外扩算术与定义域错误；跨后端逐位一致 |
| `chain` | 维度与索引；元数据；非法形状拒绝；`bitwise_equal` 区分 `-0.0`/`+0.0` 与 NaN payload；规范二进制序列化往返；损坏输入拒绝 |
| `kernel` | 对称随机游走 MH 复现性与 2D 高斯混合；自定义 `ProposalStrategy`；非法配置与非法目标拒绝；`GibbsSampler` 策略、observer 映射与复现性；非对称提议解析 `log_q`、前向/反向密度比接受与拒绝、确定性/复现性、`-0.0` 边界与配置/密度错误路径 |
| `diag` | IID 链判为 `trusted`；链间偏移触发 `high_rhat`；常数链触发 `degenerate_variance`；强自相关触发 `low_ess`；样本不足与非有限值触发对应状态；报告哈希与逐位比较；`diagnose_certified` 三态证书：IID -> `Proven`，链间偏移/低 ESS/退化/样本不足/非有限值 -> 对应 `Failed` 原因，阈值边界与 ESS 保守界分类、证书序列化往返、损坏输入拒绝与固定 golden 哈希 |
| `experiment` | 2D 高斯 MH 与 2D Ising Gibbs 同种子逐位复现；物理范围检查；序列化往返后诊断一致；非法参数拒绝；四后端 golden 哈希；非对称 MH 固定配置链哈希与诊断哈希 golden 回归；混合精度量化确定性/特殊值/ties-to-even、规范文本往返与损坏拒绝、覆盖关系、固定配置 6 配置套件 golden 与精度差异可观测 |
| `parity` | 读取 `tools/reference_fixture.json` 对 RNG/整数、detmath、Chains 规范字节与链哈希、诊断参考值进行精确/容差对拍；输出差异统计；缺失 fixture 显式 `skipped` / `dependency_missing`，损坏或不支持 fixture 返回 `invalid` |
| `sandbox` | 沙箱接口原型：`SBX1` 配置序列化/解析往返与损坏拒绝、配置/维度/精度/请求/缺失后端/内核错误显式失败、顺序降级后端与直接 `run_gaussian_mh` + `diagnose_certified` 逐位一致、`AUD1` 审计日志字段完整性与确定性哈希、可替换 `SandboxBackend` 钩子 |
| `proof` | `proof_enabled = true` 整数骨架模型：9 个可 lowering 验证条件由 Z3 5.1.0 经 `moonc-prove -prove-whyml` 证明通过（0 unknown / 0 failure）；4 个 `proof_axiomatized: true` trusted surface（`rejection_sample_model`、`serialized_payload_bytes_model`、`dimensions_positive_loop_model`、`serialized_length_valid_model`）；3 个桥接测试验证固定样例与现有实现一致 |

`sandbox` 降级后端复用 2D Gaussian MH（seed=2024, 4 chains, 250 steps, burn-in 50）配置，测试断言链哈希 `3271762360128511071`、诊断哈希 `16021490037239663410` 与直接调用一致；证书哈希通过 `diagnose_certified` 逐位比较。该对拍只验证固定配置的接口一致性，不代表安全隔离或配额强制。

### 2.3 跨后端 golden 事实

以下配置产生相同的链哈希与诊断哈希并在测试中硬编码校验（原有两项覆盖 wasm / wasm-gc / js / native 四后端基线；本次新增非对称配置已在 wasm / wasm-gc / js / native 四后端实测一致）：

| 实验 | 配置 | 链哈希（FNV-1a 64） | 诊断哈希（FNV-1a 64） |
| --- | --- | --- | --- |
| 2D Gaussian MH | seed=2026, 8 chains, 2000 steps, burn-in 300 | `9033267802878035295` | `7566172569417617052` |
| 2D Ising Gibbs | seed=4242, 8 chains, 1600 steps, burn-in 300, 6×6, beta=0.3 | `212066465830092346` | `5110848853310869545` |
| 2D Gaussian 非对称 MH | `AsymmetricRandomWalkProposal(2, 1.0, 1.3)`, seed=2028, 8 chains, 4000 steps, burn-in 500 | `9291129376794550844` | `6725679070547777551` |

对应 `DiagnosticReport` 状态均为 `trusted`（阈值：R-hat ≤ 1.01 且 ESS ≥ 400；该分类是启发式标签，不是统计证书）。

混合精度实验套件固定配置 golden（`experiment/mixed_precision_test.mbt` 硬编码断言；wasm / wasm-gc / js / native 四后端实测一致）：

| 实验 | 精度模式 | 接受率 | 链哈希（FNV-1a 64） | 诊断哈希（FNV-1a 64） | 规范文本哈希（FNV-1a 64） |
| --- | --- | --- | --- | --- | --- |
| 2D Gaussian MH（seed=2024, 4 chains, 250 steps, burn-in 50, scale=1.1） | `f64` | 0.691 | `3271762360128511071` | `16021490037239663410` | `15796413333811559112` |
| 同上 | `sim_f32` | 0.691 | `12973448680154756919` | `9957446642210064736` | `8651756802725718817` |
| 同上 | `sim_f16` | 0.683 | `3084304418068579363` | `14152146442073386685` | `17596946203380213701` |
| 2D Ising Gibbs（seed=4242, 4 chains, 120 steps, burn-in 20, size=4, beta=0.3） | `f64` | 1.0 | `11686785285317667368` | `1908322809518593718` | `5808180413276893721` |
| 同上 | `sim_f32` | 1.0 | `11686785285317667368` | `1908322809518593718` | `9737852687081990184` |
| 同上 | `sim_f16` | 1.0 | `17711974131914019600` | `1758650542852721483` | `15696329193810843312` |

以上 6 条记录整体证书状态均为 `failed`（原因 `rhat_above_threshold`），所有参数的 R-hat/ESS/MCSE 点估计均落入对应工程区间（覆盖标记 `inside`，未出现保守 ESS）；输出同时记录区间上下界、原因码与覆盖标记。

区间认证证书另有固定 golden 哈希，在 wasm / wasm-gc / js / native 四后端一致（`diag/certificate_test.mbt` 中硬编码断言）：

| 证书场景 | 配置 | 状态 | 证书哈希（FNV-1a 64） |
| --- | --- | --- | --- |
| IID 链 | seed=11, 4 chains, 250 steps | `Proven`（`within_threshold`） | `8333613478096410587` |
| 交替 ±1 链 | 2 chains, 4 steps | `Failed`（`ess_below_threshold_conservative_ess`，`ess_conservative=true`） | `5908222938292943109` |

### 2.4 Python 参考实现对拍

- 参考脚本：`tools/gen_reference.py`；生成命令：`python tools/gen_reference.py --output tools/reference_fixture.json`；样本 fixture：`tools/reference_fixture.json`（由本次实际运行生成）。
- 实际生成环境：Python 3.12.0、NumPy 2.5.4、SciPy 1.18.1、ArviZ 1.4.0（先检测到缺失，随后通过 `python -m pip install arviz` 安装）；`reference_backends=stdlib,numpy,scipy,arviz`，`diagnostics_backends=stdlib,numpy,arviz`，`detmath_backends=math,numpy,scipy`。
- 实际 SciPy/ArviZ 使用方式：SciPy 用于 detmath 参考值（`scipy.special.expm1` + 1 近似 exp、`scipy.special.xlogy(1.0, x)` 计算 log、`scipy.linalg.sqrtm` 计算 1×1 矩阵平方根）；ArviZ 1.4.0 通过 `arviz.rhat(data, method="split")` 对主 Chains fixture 生成 split R-hat 参考并纳入容差对拍；ArviZ 的 `ess(method="bulk")` 与 `mcse(method="mean")` 使用不同估计器定义，只作为信息性参考记录在 fixture 中，不冒充与项目 Geyer ESS/MCSE 的等价实现。
- 覆盖范围：SplitMix64 固定输入向量、xoshiro256** seed=0 输出/状态哈希/输出哈希、seed=42 的 `uniform_open01` 与 `next_below(17)` 确定性输出；20 组 `det_exp` / `det_log` / `det_sqrt` 输入与 Python `math` / NumPy / SciPy 容差对拍；11 个 detmath 特殊值归类；5 个 Chains fixture（多参数正常链、常数退化、样本不足、非有限输入、±0 退化）的规范二进制字节/链哈希精确对拍与 Python/NumPy R-hat/ESS/MCSE 诊断参考，以及主 fixture 的 ArviZ split R-hat 参考。
- 容差（写入 fixture）：`det_exp` abs `1e-15` / rel `1e-12`；`det_log` abs `1e-14` / rel `1e-12`；`det_sqrt` abs `1e-15` / rel `1e-12`（基于 `ApproxError` 工程界加少量余量）；诊断量 abs `1e-12` / rel `1e-9`（基于 `det_sqrt` 工程界及不同求和顺序/独立参考实现的保守跨实现容差，不是形式化误差界）。比较式为 `abs(actual-reference) <= abs_tol + rel_tol * abs(reference)`。
- 实际结果（`moon run tools/parity_check -- tools/reference_fixture.json`）：`status=passed`，`exact=73/73`，`tolerance=74/74`，`max_abs_error=4.440892098500626e-16`，`max_rel_error=1.2985370998879047e-13`，`failures=0`。
- 缺失 fixture 的 CLI 结果为 `status=skipped`，原因包含 `dependency_missing`；生成器同时写出测试用嵌入快照 `parity/reference_fixture_data_test.mbt`（供无文件系统的 wasm-gc / js 测试读取），MoonBit 测试只读取该已提交快照，不启动 Python 子进程；`tools/parity_check` CLI 读取 `tools/reference_fixture.json`；损坏或不支持版本的 fixture 返回 `invalid`。

### 2.5 整数骨架形式化规格与 `moon prove` 边界（`proof/`）

- 规格文件：`proof/integer_spec.mbtp`（谓词、逻辑模型函数与引理）、`proof/integer_model.mbt`（带契约的整数模型）、`proof/integer_model_test.mbt`（3 个桥接测试）；`proof/moon.pkg` 启用 `proof_enabled = true`。现有 `rng` / `chain` / `sandbox` 运行时代码与公开 API 未修改。
- 已编写的整数不变量：

| 覆盖区域 | 规格/契约 |
| --- | --- |
| `Chains` 扁平化索引 | `dimensions_positive`、`chain_index_in_bounds`、`chain_offset_logic`、`chain_offset_invariant`、`chain_offset_model` 的 `proof_require` / `proof_ensure` / `proof_assert`，以及 `chain_offset_nonnegative`、`chain_offset_below_total` 引理 |
| 维度/序列化长度 | `serialized_dimensions_valid_model`（普通契约，已证明）；`serialized_payload_bytes_model`、`serialized_length_valid_model` 改为 `proof_axiomatized: true` trusted surface（lowering 不支持 Int32→Int64 转换）；`serialized_payload_bytes_post` / `serialized_length_invariant` 保留维度和正性、8 字节对齐与上界 `<= 17179869176L`，精确的 `n_chains * n_steps * n_params * 8` 乘积等式不在求解器契约内、仅由桥接测试覆盖；`dimensions_positive_loop_model` 改为 axiomatized trusted surface（lowering 不支持 `FixedArray::from_array`） |
| RNG 整数运算 | `next_below_pre`、`next_below_post`、`next_below_value_accepted`（弱化为 `(0 < upper_bound) && (value >= 0UL)`，移除不支持的 UInt64 转换/模运算）、`next_below_range_model`、`next_below_result_range_lemma`（对应 VC 已证明）；`rejection_sample_model` 使用 `proof_axiomatized: true` 显式标注 trusted surface |
| 沙箱配置 | `sandbox_dimension_valid_model`、`sandbox_quota_valid_model`、`sandbox_config_valid_model` 与 `sandbox_config_positive_invariants`：维度/链参数/配额正向约束与 `burn_in >= 0` |

- 已通过类型/语法检查：`moon check --deny-warn` 通过（0 警告），`.mbtp` 逻辑声明与 `.mbt` 契约均通过检查；3 个桥接测试通过，wasm / wasm-gc / js / native 四后端测试总数为 70 passed / 0 failed。
- 已证明（2026-12-26，Z3 5.1.0）：直接调用 `moonc-prove -emit-only` 与 `moonc-prove -prove-whyml`（`moonc` 内置 Why3 runtime，Z3 5.1.0 在 PATH 中）退出码 0，proof report `result=success`，`valid=9, invalid=0, timeout=0, oom=0, step_limit=0, unknown=0, failure=0`；9 个已证明目标为 `chain_offset_nonnegative'vc`、`chain_offset_below_total'vc`、`next_below_result_range_lemma'vc`、`chain_offset_model'vc`、`serialized_dimensions_valid_model'vc`、`next_below_range_model'vc`、`sandbox_dimension_valid_model'vc`、`sandbox_quota_valid_model'vc`、`sandbox_config_valid_model'vc`。Why3 session 显示每个目标由 Z3 5.1.0 `status="valid"` 关闭。
- Trusted surface（`proof_axiomatized: true`，未声称已证明，共 4 个函数）：`rejection_sample_model`（UInt64 模运算/转换与拒绝采样循环语义）、`serialized_payload_bytes_model` 与 `serialized_length_valid_model`（当前 lowering 不支持 Int32→Int64 转换）、`dimensions_positive_loop_model`（当前 lowering 不支持 `FixedArray::from_array`）。
- E4207 修复记录：此前 `moon prove proof --output-json` 产生 20 条 E4207 lowering 诊断；本次通过为上述 3 个函数添加 `proof_axiomatized: true` + `proof_reasoning`，并将 `serialized_payload_bytes_post` / `serialized_length_invariant` / `next_below_value_accepted` 弱化为 lowering 可接受的谓词后，E4207 全部消除（当前 `moon prove` stdout 为空、无任何 4207 诊断），`.mlw`/`.mi` 正常生成。精确的 payload 乘积等式与循环实现仅在桥接测试固定样例上验证，不再是求解器契约的一部分。
- 本机 `moon prove` 实际状态：已通过 winget 安装 Microsoft.Z3 `5.1.0`（`z3 --version` 输出 `Z3 version 5.1.0 - 64 bit`）；`moonc` 内置 Why3 runtime（PATH 中无外部 `why3.exe`）。将 Z3 `bin` 目录加入 PATH 后运行 `moon prove proof --output-json` 退出码为 `1`，stdout 为空，stderr 为 `anomaly: Unix.Unix_error(Unix.EINVAL, "mkdir", "\\\\?")`，report 为 `{"result":"harness_error",...}`：这是 `moon` CLI 在 Windows 上将 `.mlw` 路径规范化为 `\\?\` 扩展长度路径后由内置 Why3 触发的主机侧 harness 异常，不是 lowering 或证明失败。同一 `.mlw` 用相对路径直接调用 `moonc-prove -prove-whyml` 成功（见上）；把 `why3.conf` 中 Z3 路径改为不存在路径的 negative control 报告 `result=proof_failure`、`failure=39`、首条失败为 `Failure(no prover available)`，确认成功运行确实调用了 Z3 5.1.0。以上命令、退出码、stdout/stderr、report 与已证明目标列表的真实记录均保存在 `docs/proof-output.json`。
- 历史环境说明：`docs/proof-output.json` 的 `environment.moon_version` 记录的 `moon 0.1.20261207` / `moonc v1.0.0-rc2+ca74ebe6d` 是该证明证据生成时的历史工具链；当前验证环境已升级为 `moon 0.1.20261218` / `moonc v1.0.0-rc3+59b6157b9`，历史记录保持原样不改写。
- 手动复现命令（新开 PowerShell 让 winget 更新后的 PATH 生效，或显式把 Z3 `bin` 目录加入 PATH）：

```powershell
z3 --version
# moon CLI wrapper：当前 Windows 上在 harness 阶段报 mkdir "\\\\?" 异常（E4207 已消除）
moon prove proof --output-json
# 直接调用同一 emit + prove 两步（相对路径）；report 应为 valid=9
$moonHome = if ($env:MOON_HOME) { $env:MOON_HOME } else { "$env:USERPROFILE\.moon" }
& "$moonHome\bin\moonc-prove.exe" ./proof/integer_model.mbt ./proof/integer_spec.mbtp -whyml-output-path ./_build/verif/proof/pkg_6_hp0200_28_moonbit_x2dmcmc_x2dcertified_5_proof.mlw -emit-only -pkg hp0200/moonbit-mcmc-certified/proof -pkg-type library -i "$moonHome/lib/core/_build/wasm/release/bundle/builtin/builtin.mi:moonbitlang/core/builtin" -i "$moonHome/lib/core/_build/wasm/release/bundle/prelude/prelude.mi:prelude" -pkg-sources hp0200/moonbit-mcmc-certified/proof:./proof -workspace-path . -all-pkgs ./_build/wasm/debug/prove/all_pkgs.json
& "$moonHome\bin\moonc-prove.exe" -prove-whyml ./_build/verif/proof/pkg_6_hp0200_28_moonbit_x2dmcmc_x2dcertified_5_proof.mlw -proof-report-output-path ./_build/verif/proof/proof.proof.json -why3-config ./_build/verif/why3.conf -why3-loadpath "$moonHome\lib\prelude_proof"
```

- 明确不在范围：IEEE-754 浮点与舍入误差、`detmath` 数值内核与 `Interval` 包含关系、R-hat/ESS/MCSE 统计诊断与三态证书、混合精度软件模拟、沙箱能力字符串/隔离/配额强制、链二进制格式的字节级/UTF-32 编码细节；当前整数证明模型使用数学整数，不建模运行时溢出；模型函数与现有运行时实现仅由固定样例测试桥接，不构成精化证明。

## 3. 未覆盖与已知风险

### 3.1 形式化与数值证书

- 无浮点运算 IEEE-754 正确性证明、区间端点舍入证明或形式化统计证明。
- `det_exp` / `det_log` / `det_sqrt` 不是正确舍入实现；其误差界（约 `1e-13` 相对量级）是工程界，未对所有输入给出机器检查证明。
- `Interval` 对 `exp` / `log` / `sqrt` 的外扩基于上述工程界与 `next_up` / `next_down`，在极端值、次正规数边界和 NaN/Inf 组合上未穷尽验证。
- `diag.diagnose_certified` 的 R-hat / ESS / MCSE 区间来自 `detmath::Interval` 外扩传播（输入 double 作为精确点区间，基于既有 `ApproxError` 工程界、`next_up` / `next_down` 与区间 `sqrt` 实现），是工程区间传播，不是机器检查的 IEEE-754 舍入证明或定理证明；新增的 `proof/` 整数骨架 9 个可 lowering 验证条件已由 Z3 5.1.0 经 `moonc-prove -prove-whyml` 证明通过（Windows 上 `moon prove` CLI wrapper 在 harness 阶段因 `\\?\` 路径规范化报 `mkdir "\\\\?"` 异常；见 `docs/proof-output.json`），但不构成该证书或浮点/区间/统计结论的证明工件；仓库不包含 Lean / Coq / Isabelle 证明产物，也未提交 Why3 session 构建产物，仅保存真实运行输出记录。
- 三态证书 `Proven` / `Undecidable` / `Failed` 只是区间包络相对于既有阈值（R-hat ≤ 1.01、ESS ≥ 400）的分类，不是统计收敛证明；`Proven` 不保证链已收敛、后验均值无偏或区间覆盖正确，`Failed` 不是假设检验结论，`Undecidable` 也不代表发散或非收敛。
- ESS 严格区间传播遇到 Geyer pair 区间跨越 0 时，改用保守截断界计算 `ess_interval` 并设置 `ess_conservative = true`，原因码标记保守分支；该区间仍由外扩区间传播得到，不是普通 f64 点估计，不得把单侧保守下界当作双侧区间。无法建立有效包络时证书标记 `Undecidable` 并给出区间错误原因。
- MCSE 区间由 `var_hat` 区间与 ESS 区间经 `Interval::div` / `Interval::sqrt` 传播；MCSE 只报告上下界，不引入新的通过/失败阈值。区间跨零、定义域或非有限区间分别以 `interval_division_by_zero` / `interval_domain_error` / `interval_non_finite` 等原因处理。
- 证书的规范序列化（`CERT` v1）与 `hash` 只保证确定性编码与位级比较，不构成对证书数值含义的独立背书；严格边界和后续形式化证明仍属未覆盖范围。
- 混合精度实验的 `PrecisionSimF32` / `PrecisionSimF16` 是纯 MoonBit 整数位操作对 Double 有效位舍入的确定性软件模拟（round-to-nearest-even，保留符号与 Double 指数范围、±0/±Inf，NaN 规范化），不是硬件 f16/f32 运算或硬件认证。
- 混合精度实验的区间上下界与覆盖标记直接复用 `diagnose_certified` 工程区间；区间界为工程区间，不是形式化证明；`inside` / `outside` / `unavailable` 只表示点估计与工程区间包的包含关系（ESS 保守时仅检查下界侧），不代表统计收敛或外部参考实现误差认证。
- 已通过 `tools/gen_reference.py` 与 `parity` 对固定 fixture 进行 Python/标准库 + NumPy + SciPy detmath 参考与 ArviZ split R-hat 参考对拍；ArviZ bulk ESS/mean MCSE 因估计器定义差异仅作为信息性记录，不纳入紧容差断言。外部对拍为参考实现验证，不是机器检查证明；覆盖范围、环境与容差见 2.4。

### 3.2 统计诊断

- R-hat、ESS、MCSE 是点估计；`DiagnosticTrusted` 仅表示在给定启发式阈值下未见明显红旗，**不保证**链已收敛、后验均值无偏或区间覆盖正确。
- `diagnose` 的启发式 `DiagnosticTrusted` 与 `diagnose_certified` 的三态证书语义必须分离：前者是点估计阈值标签，后者只是工程区间包络与同一阈值的分类，二者都不是统计收敛证明。
- ESS 采用简化的 pooled autocorrelation + Geyer initial positive sequence；当前仅用 ArviZ split R-hat 对固定 fixture 做主参考（ArviZ bulk ESS/mean MCSE 为不同估计器，仅作信息性记录），未与 Stan / ArviZ 等参考实现在多种病态目标上系统对照。
- 未实现多链 split-R-hat 之外的高级诊断（如 Pareto-smoothed importance sampling、rank-normalized split-R-hat、divergence 检查等）。

### 3.3 跨后端 bit-exact 的边界

- 当前实测环境为 Windows x64 + MSVC `14.44.35207` + MoonBit `0.1.20261218`（`moonc v1.0.0-rc3+59b6157b9`）的四个后端；Linux / macOS native 及其他编译器版本依赖 CI 验证。
- 编译器若启用 FMA 收缩或改变浮点优化假设，可能改变最低位；测试中的 golden 哈希会暴露回归，但这不是对任意工具链的证明。
- JS 后端的浮点语义依赖宿主引擎对 IEEE-754 double 的实现；未测试所有浏览器/Node 版本。
- 非对称 MH 新 golden 在 wasm / wasm-gc / js / native 四后端实测一致；Windows MSVC 组合由 `scripts/verify.ps1` 验证。
- 混合精度套件 golden 在 wasm / wasm-gc / js / native 四后端实测一致；硬件 f16/f32 或平台 `Float` 行为未验证，软件模拟不等价于硬件低精度运算。

### 3.4 随机数与安全

- xoshiro256** + SplitMix64 是确定性、非密码学 PRNG，不适用于安全敏感场景。
- 链种子通过额外的 SplitMix64 混合派生，以避免相邻链共享初始状态混合输出；该设计未做密码学分析。

### 3.5 采样器与模型覆盖

- 已实现对称随机游走 MH、具体非对称均匀随机游走 MH（`AsymmetricRandomWalkProposal` + `run_mh_asymmetric`）与 Gibbs 策略接口；自适应 MH、HMC/NUTS、并行回火、slice sampling 等未实现。当前只覆盖具体非对称提议实现，不代表任意提议下的收敛/遍历性证明。
- 非对称提议密度定义域边界：`AsymmetricRandomWalkProposal::log_q` 仅在增量位于 `[-left_scale, +right_scale]` 且输入有限时返回有限对数密度，support 外返回 `-infinity`（零密度）；NaN / `+infinity` 提议密度被内核拒绝为 `KernelErrorInvalidProposalDensity`；未验证任意自定义提议的密度归一化、详细平衡或理论遍历性。
- 端到端实验仅覆盖 2D 各向同性高斯与 6×6 2D Ising（周期边界）；非对称 MH golden 仅覆盖固定提议与固定配置；混合精度套件只覆盖 2D Gaussian MH 与 2D Ising Gibbs 的固定精度模拟配置，未覆盖真实硬件低精度、向量化或任意模型；未覆盖真实高维后验、分层模型、离散-连续混合模型。

### 3.6 序列化与沙箱

- 链二进制格式为版本 1（`MCMC` magic + version + header + UTF-32LE 字符串 + 原始 IEEE-754 位模式）；未承诺向后兼容、校验和或认证加密。
- `sandbox` 包仅为最小 Wasm/Agent 沙箱执行接口原型与确定性内存/顺序降级后端（`InProcessBackend`）；`SandboxQuota` / `SandboxCapabilities` 字段仅作为声明元数据记录并序列化，当前不强制资源上限、文件系统/网络或模块权限限制。
- 当前不启动真实 Wasm 组件/宿主运行时，不提供操作系统级安全隔离；`InProcessBackend` 仅路由 `Gaussian2DMH` + `PrecisionF64` 到既有 `run_gaussian_mh` / `diagnose_certified`，`sim_f32` / `sim_f16` 显式返回 `unsupported_precision`。不得将接口原型或审计日志视为安全隔离或配额强制的证明。
- `SBX1` 配置与 `AUD1` 审计日志是确定性规范文本 + FNV-1a 64 位指纹，不含认证加密或签名字段；损坏或不一致文本解析返回 `None`。
- GitHub Actions 工作流已配置四后端矩阵，且 `stable-check` 已在当前仓库的 GitHub Actions 上实际运行成功（3 OS × 4 后端 12 个矩阵项通过；历史验证基线提交 `50d29c1`，v0.2.2 发布前最新 main 验证运行 `51953398876`）；后续改动仍以实际 CI 运行结果为准。本机 native 与 `scripts/verify.ps1` 的手动复现命令保留在下方第 4 节，适用范围仍限当前已验证环境。

### 3.7 外部参考对拍边界

- 外部对拍为参考实现验证，不是机器检查证明或统计收敛证明；`parity` 通过只说明固定 fixture 下 MoonBit 结果与 Python/NumPy 参考在声明的精确/容差规则内一致。
- 当前仅覆盖 `tools/reference_fixture.json` 中的固定输入、固定 Chains 与有限特殊值集合，不代表对所有输入域、任意 MCMC 模型或全部目标分布的数值正确性保证。
- 可选依赖降级规则：无 NumPy 时仅运行标准库参考并标注 `backend=stdlib`；无 SciPy/ArviZ 时不伪造对应结果并保留 `null`/缺失字段；本机 SciPy 1.18.1 已用于 detmath 参考，ArviZ 1.4.0 已用于 split R-hat 参考，ArviZ bulk ESS/mean MCSE 仅作信息性记录；未进行 Stan / coda / MCMCChains.jl 等系统对拍。
- 容差是 fixture 中显式声明的跨实现比较阈值，不是形式化误差界；实际 fixture 与测试均不启动 Python/SciPy 子进程，重新生成 fixture 需手动运行 `tools/gen_reference.py`。
- 缺失 fixture 显式返回 `skipped` / `dependency_missing`，损坏或不支持版本返回 `invalid`，均不得当作通过。

### 3.8 整数骨架形式化验证边界

- `moon check --deny-warn` 通过只说明逻辑声明/契约通过类型与语法检查；当前另有 9 个由 lowering 生成的整数骨架验证条件由 Z3 5.1.0（`moonc` 内置 Why3 runtime，直接调用 `moonc-prove -emit-only` + `moonc-prove -prove-whyml`）证明通过：Why3 report `valid=9, invalid=0, timeout=0, oom=0, step_limit=0, unknown=0, failure=0`，目标列表见第 1 节；`.mlw`/`.mi` 与 Why3 session 位于 `_build/`，未提交。缺少 Z3 的 negative control 为 `failure=39` / `no prover available`，确认 Z3 5.1.0 确实被调用。
- `moon prove proof --output-json` 的 E4207 lowering 错误已修复（stdout 无诊断）；本机 Windows 上该 CLI wrapper 仍因将路径规范化为 `\\?\` 在求解器前报 `anomaly: Unix.Unix_error(Unix.EINVAL, "mkdir", "\\\\?")`、`harness_error`（退出 1），这不属于证明失败；直接调用同一两步已取得上述 9 个证明。真实命令、退出码与输出见 `docs/proof-output.json`。
- trusted surface（`proof_axiomatized: true`，未声称已证明，共 4 个函数）：`rejection_sample_model`（UInt64 模运算/转换与拒绝采样循环语义）、`serialized_payload_bytes_model` 与 `serialized_length_valid_model`（lowering 不支持 Int32→Int64 转换）、`dimensions_positive_loop_model`（lowering 不支持 `FixedArray::from_array`）；`serialized_payload_bytes_post` / `serialized_length_invariant` / `next_below_value_accepted` 已弱化为 lowering 可接受谓词，精确 payload 乘积等式与循环实现仅由固定样例桥接测试覆盖，不是求解器契约的一部分。
- 不在范围：浮点运算与区间/误差界、统计收敛或诊断证书、混合精度 / 硬件 f16/f32、沙箱隔离/配额/权限强制、运行时机器整数溢出、模型函数与运行时实现的精化等价；这些仅由既有测试（或尚未覆盖）负责，不是形式化证明。

## 4. 复现方式

```powershell
# 格式、检查与四后端测试（Windows 自动激活 MSVC）
pwsh -File .\scripts\verify.ps1
# 运行混合精度实验套件（规范文本输出）
moon run cmd/main -- experiment
# 重新生成 Python 参考 fixture（需 Python；本机使用 NumPy 2.5.4 + SciPy 1.18.1 + ArviZ 1.4.0）
python tools/gen_reference.py --output tools/reference_fixture.json
# 运行 MoonBit 侧参考对拍并输出差异报告
moon run tools/parity_check -- tools/reference_fixture.json
```

四后端与 `scripts/verify.ps1` 复现命令：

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
```

已安装 Z3 5.1.0（winget）后的证明命令（`moonc` 内置 Why3 runtime；真实输出见 `docs/proof-output.json`）：

```powershell
# 新开 PowerShell 使 winget 的 Z3 路径生效，或临时将 Z3 的 bin 目录加入 PATH
z3 --version
# moon CLI wrapper：E4207 已消除；本机 Windows 在 harness 阶段报 mkdir "\\\\?" 异常（harness_error）
moon prove proof --output-json

# 直接调用同一 emit + prove 两步（相对路径）；report 应为 valid=9 / failure=0
$moonHome = if ($env:MOON_HOME) { $env:MOON_HOME } else { "$env:USERPROFILE\.moon" }
& "$moonHome\bin\moonc-prove.exe" ./proof/integer_model.mbt ./proof/integer_spec.mbtp -whyml-output-path ./_build/verif/proof/pkg_6_hp0200_28_moonbit_x2dmcmc_x2dcertified_5_proof.mlw -emit-only -pkg hp0200/moonbit-mcmc-certified/proof -pkg-type library -i "$moonHome/lib/core/_build/wasm/release/bundle/builtin/builtin.mi:moonbitlang/core/builtin" -i "$moonHome/lib/core/_build/wasm/release/bundle/prelude/prelude.mi:prelude" -pkg-sources hp0200/moonbit-mcmc-certified/proof:./proof -workspace-path . -all-pkgs ./_build/wasm/debug/prove/all_pkgs.json
& "$moonHome\bin\moonc-prove.exe" -prove-whyml ./_build/verif/proof/pkg_6_hp0200_28_moonbit_x2dmcmc_x2dcertified_5_proof.mlw -proof-report-output-path ./_build/verif/proof/proof.proof.json -why3-config ./_build/verif/why3.conf -why3-loadpath "$moonHome\lib\prelude_proof"
```

在 Linux / macOS 上（确保 `cc` 可用）：

```bash
moon fmt --check
moon check --deny-warn
for target in wasm wasm-gc js native; do
  moon test --target "$target" --deny-warn
done
```

当前整数骨架的 9 个可 lowering 验证条件已通过直接 `moonc-prove` 两步由 Z3 5.1.0 证明并从 Why3 session 核对；`moon prove` 的 Windows harness 路径异常与 4 个 `proof_axiomatized` trusted surface 仍如实记录。如需将其他“已测试”能力提升为“已证明”，应实际运行并审查求解器输出，而不是仅修改规格、`moon check` 结果或本文件的措辞。
