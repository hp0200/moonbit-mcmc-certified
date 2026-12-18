# 验证边界（Verification Boundary）

本文档明确区分三类陈述：**已证明（formally proven）**、**已测试（tested）**、**未覆盖（not covered / planned）**。项目名中的 `certified` 表示研究方向与验证纪律，不代表 M0 已具备机器检查的统计或数值证书。

## 1. 已证明（Formally Proven）

**当前 M0：无。**

- 仓库不包含 Lean / Coq / Isabelle / Why3 / SAW / SMT 等形式化证明脚本或证明产物。
- `detmath` 中的 `ApproxError` 与 `Interval` 是**工程误差界与外扩区间运算**，不是经证明助手验证的舍入误差定理。
- `diag` 中的 R-hat / ESS / MCSE 是有限样本点估计，不构成“链已收敛”或“后验统计量误差有保证”的数学证明。
- 跨后端 bit-exact 由测试与 golden 哈希验证，不是对任意编译器/硬件组合的证明。

## 2. 已测试（Tested）

以下内容已在本机实际运行命令验证。测试环境：

- OS：Windows 11（NT 10.0.26200.0），x64
- Shell：PowerShell 7
- MoonBit：`0.1.20261207`（`moonc v1.0.0-rc2+ca74ebe6d`）
- C 工具链：MSVC `14.44.35207` + Windows SDK `10.0.26100.0`
- Git：`2.56.0`

### 2.1 实际验证命令与结果

| 命令 | 结果 |
| --- | --- |
| `moon fmt --check` | 通过 |
| `moon check --deny-warn` | 通过（0 警告） |
| `moon test --target wasm --deny-warn` | **37 passed / 0 failed** |
| `moon test --target wasm-gc --deny-warn` | **37 passed / 0 failed** |
| `moon test --target js --deny-warn` | **37 passed / 0 failed** |
| `moon test --target native --deny-warn`（经 `scripts/env.ps1` 激活 MSVC） | **37 passed / 0 failed** |

### 2.2 分模块测试覆盖

| 模块 | 已验证行为 |
| --- | --- |
| `rng` | SplitMix64 参考向量；xoshiro256** 固定种子输出；状态序列化/恢复/clone；输出哈希；拒绝非法状态；跨后端哈希一致 |
| `detmath` | `det_exp` / `det_log` / `det_sqrt` 参考值精度；特殊值策略；有限性分类；`ApproxError` 判定；`Interval` 外扩算术与定义域错误；跨后端逐位一致 |
| `chain` | 维度与索引；元数据；非法形状拒绝；`bitwise_equal` 区分 `-0.0`/`+0.0` 与 NaN payload；规范二进制序列化往返；损坏输入拒绝 |
| `kernel` | 对称随机游走 MH 复现性与 2D 高斯混合；自定义 `ProposalStrategy`；非法配置与非法目标拒绝；`GibbsSampler` 策略、observer 映射与复现性 |
| `diag` | IID 链判为 `trusted`；链间偏移触发 `high_rhat`；常数链触发 `degenerate_variance`；强自相关触发 `low_ess`；样本不足与非有限值触发对应状态；报告哈希与逐位比较 |
| `experiment` | 2D 高斯 MH 与 2D Ising Gibbs 同种子逐位复现；物理范围检查；序列化往返后诊断一致；非法参数拒绝；四后端 golden 哈希一致 |

### 2.3 跨后端 golden 事实

以下配置在所有四个后端（wasm、wasm-gc、js、native）产生完全相同的链哈希与诊断哈希（测试中硬编码校验）：

| 实验 | 配置 | 链哈希（FNV-1a 64） | 诊断哈希（FNV-1a 64） |
| --- | --- | --- | --- |
| 2D Gaussian MH | seed=2026, 8 chains, 2000 steps, burn-in 300 | `9033267802878035295` | `7566172569417617052` |
| 2D Ising Gibbs | seed=4242, 8 chains, 1600 steps, burn-in 300, 6×6, beta=0.3 | `212066465830092346` | `5110848853310869545` |

对应 `DiagnosticReport` 状态均为 `trusted`（阈值：R-hat ≤ 1.01 且 ESS ≥ 400；该分类是启发式标签，不是统计证书）。

## 3. 未覆盖与已知风险

### 3.1 形式化与数值证书

- 无浮点运算 IEEE-754 正确性证明、区间端点舍入证明或形式化统计证明。
- `det_exp` / `det_log` / `det_sqrt` 不是正确舍入实现；其误差界（约 `1e-13` 相对量级）是工程界，未对所有输入给出机器检查证明。
- `Interval` 对 `exp` / `log` / `sqrt` 的外扩基于上述工程界与 `next_up` / `next_down`，在极端值、次正规数边界和 NaN/Inf 组合上未穷尽验证。

### 3.2 统计诊断

- R-hat、ESS、MCSE 是点估计；`DiagnosticTrusted` 仅表示在给定启发式阈值下未见明显红旗，**不保证**链已收敛、后验均值无偏或区间覆盖正确。
- ESS 采用简化的 pooled autocorrelation + Geyer initial positive sequence；未与 Stan / ArviZ 等参考实现在多种病态目标上系统对照。
- 未实现多链 split-R-hat 之外的高级诊断（如 Pareto-smoothed importance sampling、rank-normalized split-R-hat、divergence 检查等）。

### 3.3 跨后端 bit-exact 的边界

- 当前实测环境为 Windows x64 + MSVC + MoonBit `0.1.20261207` 的四个后端；Linux / macOS native 及其他编译器版本依赖 CI 验证。
- 编译器若启用 FMA 收缩或改变浮点优化假设，可能改变最低位；测试中的 golden 哈希会暴露回归，但这不是对任意工具链的证明。
- JS 后端的浮点语义依赖宿主引擎对 IEEE-754 double 的实现；未测试所有浏览器/Node 版本。

### 3.4 随机数与安全

- xoshiro256** + SplitMix64 是确定性、非密码学 PRNG，不适用于安全敏感场景。
- 链种子通过额外的 SplitMix64 混合派生，以避免相邻链共享初始状态混合输出；该设计未做密码学分析。

### 3.5 采样器与模型覆盖

- 仅实现对称随机游走 MH 与 Gibbs 策略接口；非对称 MH、自适应提议、HMC/NUTS、并行回火、slice sampling 等未实现。
- 端到端实验仅覆盖 2D 各向同性高斯与 6×6 2D Ising（周期边界）；未覆盖真实高维后验、分层模型、离散-连续混合模型。

### 3.6 序列化与沙箱

- 链二进制格式为版本 1（`MCMC` magic + version + header + UTF-32LE 字符串 + 原始 IEEE-754 位模式）；未承诺向后兼容、校验和或认证加密。
- Wasm / Agent 沙箱、资源配额与权限策略尚未实现；当前仅以 `wasm` 为首选目标并提供确定性库基础。
- GitHub Actions 工作流已配置四后端矩阵，但最终是否在当前仓库的 GitHub 上全绿取决于推送后的实际 CI 运行。

## 4. 复现方式

```powershell
# 格式、检查与四后端测试（Windows 自动激活 MSVC）
pwsh -File .\scripts\verify.ps1
```

在 Linux / macOS 上（确保 `cc` 可用）：

```bash
moon fmt --check
moon check --deny-warn
for target in wasm wasm-gc js native; do
  moon test --target "$target" --deny-warn
done
```

如需将任何“已测试”能力提升为“已证明”，应在后续里程碑中补充独立的证明工件与机器检查流程，而不是修改本文件的措辞。
