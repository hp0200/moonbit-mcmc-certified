# 性能基准参考结果（Benchmark）

本文档记录 `bench/` 跨后端混合精度性能基准的参考运行结果。基准入口复用 `experiment.mixed_precision_suite_configs()` 与 `experiment.run_mixed_precision_record()`，不重复实现采样或诊断逻辑，也不改变链结果、公开 API 或既有 golden 哈希。

## 运行命令

```powershell
# 默认目标（preferred_target = wasm）
moon run --release bench

# 按后端分别运行
moon run --release --target wasm bench
moon run --release --target wasm-gc bench
moon run --release --target js bench

# Windows native 需先激活 MSVC 环境
. .\scripts\env.ps1
moon run --release --target native bench

# 可选：指定每个配置的重复次数（默认 20）
moon run --release --target wasm bench -- 50
```

说明：当前 MoonBit 版本同时提供 `moon run --release --target <backend>` 与 `moon bench`；本仓库采用可执行入口 `bench/`，以便在 stdout 同时输出确定性的链/诊断哈希与可审计的墙钟耗时，并便于按后端分别运行。计时结果不进入单元测试断言。

## 固定配置与确定性字段

基准固定使用现有的 6 配置混合精度套件，所有字段由现有实现产生：

- 2D Gaussian MH：seed=2024, n_chains=4, n_steps=250, burn-in=50, proposal scale=1.1
- 2D Ising Gibbs：seed=4242, n_chains=4, n_steps=120, burn-in=20, size=4, beta=0.3
- 重复次数：默认 20 次/配置（`repeats=20`）

| 模型 | 精度 | seed | n_chains | n_steps | 链哈希 | 接受率 | 诊断状态 | 诊断哈希 | 证书状态/原因 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `gaussian_2d_mh` | `f64` | 2024 | 4 | 250 | `3271762360128511071` | 0.691 | `high_rhat` | `16021490037239663410` | `failed` / `rhat_above_threshold` |
| `gaussian_2d_mh` | `sim_f32` | 2024 | 4 | 250 | `12973448680154756919` | 0.691 | `high_rhat` | `9957446642210064736` | `failed` / `rhat_above_threshold` |
| `gaussian_2d_mh` | `sim_f16` | 2024 | 4 | 250 | `3084304418068579363` | 0.683 | `high_rhat` | `14152146442073386685` | `failed` / `rhat_above_threshold` |
| `ising_2d_gibbs` | `f64` | 4242 | 4 | 120 | `11686785285317667368` | 1.0 | `high_rhat` | `1908322809518593718` | `failed` / `rhat_above_threshold` |
| `ising_2d_gibbs` | `sim_f32` | 4242 | 4 | 120 | `11686785285317667368` | 1.0 | `high_rhat` | `1908322809518593718` | `failed` / `rhat_above_threshold` |
| `ising_2d_gibbs` | `sim_f16` | 4242 | 4 | 120 | `17711974131914019600` | 1.0 | `high_rhat` | `1758650542852721483` | `failed` / `rhat_above_threshold` |

## 参考耗时

以下为本次在 Windows x64 + MSVC `14.44.35207` + MoonBit `0.1.20261207`（历史环境：benchmark 记录生成时的工具链，计时数据未在新工具链上重跑）下的真实运行输出摘要。`elapsed_ms` 是每个配置重复 20 次调用 `run_mixed_precision_record` 的总墙钟耗时（`env.now()` 毫秒粒度，包含采样、诊断、证书与记录构建，不包含进程启动与编译时间）。

| 模型 | 精度 | wasm (ms) | wasm-gc (ms) | js (ms) |
| --- | --- | ---: | ---: | ---: |
| `gaussian_2d_mh` | `f64` | 194 | 41 | 166 |
| `gaussian_2d_mh` | `sim_f32` | 190 | 32 | 134 |
| `gaussian_2d_mh` | `sim_f16` | 182 | 30 | 129 |
| `ising_2d_gibbs` | `f64` | 41 | 13 | 67 |
| `ising_2d_gibbs` | `sim_f32` | 43 | 14 | 66 |
| `ising_2d_gibbs` | `sim_f16` | 40 | 12 | 63 |

说明：

- 运行命令分别为 `moon run --release --target wasm bench`、`moon run --release --target wasm-gc bench`、`moon run --release --target js bench`。
- 计时受机器负载、编译器版本、宿主引擎、缓存与运行次数影响，存在明显波动；上表仅为参考样本，不是性能承诺。重复运行的数值可能不同，但确定性字段（链哈希、诊断哈希、接受率与状态）保持一致。
- 按当前验证安排，native 目标与 `scripts/verify.ps1` 由人工在 MSVC 环境执行；可直接运行 `moon run --release --target native bench` 补充 native 计时。

## 边界

- 基准仅调用现有确定性实现，不引入平台 `libm` 或平台随机源，不修改 chain 序列化格式或既有 golden 哈希。
- 墙钟耗时是机器与后端相关的参考值，不写入单元测试断言，也不代表生产性能或统计收敛保证。
- 混合精度中的 `sim_f32` / `sim_f16` 是纯 MoonBit 软件降低精度模拟，不是硬件 f16/f32 性能或精度认证。
- 固定 6 配置的诊断状态为 `high_rhat`、证书状态为 `failed` 是现有固定回归夹具的性质，不代表实现回归或统计收敛结论；详见 [docs/verification-boundary.md](verification-boundary.md)。
