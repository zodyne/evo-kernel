---
id: spc865-board-global-max-fov-drop
type: fact
status: validated
scope: project:spc865
domain: radar-doa
tags: [spc865, 板端, 视场, 丢点, 全局最大, 搜索窗]
triggers:
  - 'SPC865 点云出现缺口/丢点，怀疑板端测角裁剪而不是检测或测角算法'
  - '想靠放宽离线搜索窗找回板端丢掉的点'
  - '评估 SPC865 视场/搜索窗（中 ±15°、近 ±22°）对点云数量的影响'
  - '板端角谱在 sinθ∈[-1,1) 取 256 点 FFT 全局最大（失败信号：最大峰落在视场外时整点被丢）'
  - '报告点云统计时把板端丢点混进算法误差里'
created: 2026-10-15
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:b75056d8-6293-4939-92d9-e1f733edbb37
last_verified: 2026-10-15
superseded_by: null
schema_version: 1
related: [spc865-near-beam-grating-alias-share, spc865-coarray-nnls-pointcloud-stability-no-gain]
---

# SPC865 板端在全谱取全局最大、视场外丢点；离线放宽搜索窗补不回来

**主张**：SPC865 板端测角在整个 `sinθ∈[-1,1)` 上对 256 点 FFT 取全局最大值，最大值落在当前搜索窗外就丢掉这个点（`aoaprochwa.c:1612`）。这是点云缺口的结构性来源之一（本会话板端丢点仿真记录 14–18%）；而在离线链路上把中波束搜索窗从 ±15° 放宽到 ±25°/±30°，n=26246 个命中里只有 1.3% 的读数变化 >2°——说明放宽搜索窗不是补点的办法，评估视场收益必须区分板端裁剪与离线重算。

**为什么**：板端不是「按方向图找所有峰再取视场内最强」，只有全谱 argmax；只要最强峰落在视场外（被近场强散射体/旁瓣/杂波顶到），即使视场内存在真实目标峰也会整点丢失，且离线拿到的是已丢点的结果，无法恢复。而离线重算时放宽窗口只影响影子栅瓣是否进入候选，实测影响很小。

**证据（切片命令 ↔ 结果）**
- 报告正文（`research/rx-beamforming/report/SPC865_RXBF_REPORT.tex` 第 319 行）：`板端在整个 $\sin\theta\in[-1,1)$ 上取 256 点 FFT 的全局最大值，落在视场外就丢掉这个点（\texttt{aoaprochwa.c:1612}）。`
- 板端丢点仿真产物：`generated/table_board_drop.tex`（表头 `视场 = 现行搜索窗（CFAR SNR 分档，dB） … 视场放宽到 …`）+ 图 `fig_board_drop`，由 `research/rx-beamforming/report/make_figures.py` 生成。
- 实测放宽窗口（`real_fov.py`，QD-6）：`中波束 n=26246 现窗 ±15.0° SNR 中位 27.5 dB 窗放到 ±25.0°: 读数变了(>2°) 1.3% 其中落到 |θ|>15.0° 1.5%`。
- 会话记忆摘要（本会话产出）：`发现板端视场外丢点 14–18%；未决：板端视场配置、宽角角反数据`。

**边界 / 反例**
- 14–18% 只见于本会话记忆摘要；原始按 SNR 分档的丢点表（`table_board_drop.tex`）在切片输出里被截断，引用该区间前应回跑 `make_figures.py` 重读原表。
- `aoaprochwa.c:1612` 是会话对板端源码的定位，切片中没有该文件原文；该机制来自报告转述，硬件/固件版本变更要复核。
- 1.3% 是中波束、QD-6 数据的实测；近波束（±22° 窗）与其它数据集的放宽影响未见对照数字。
- 「视场外丢点」与「影子栅瓣错读」是两件事：前者丢点，后者读错角；点云缺口与错角率报告里不要混算。

**失败信号（未来命中即该想起本条）**
- 有人想用离线把搜索窗放宽来恢复点云数量。
- 点云在近距离/大角度处成片缺失，却只排查检测门限与测角算法。
