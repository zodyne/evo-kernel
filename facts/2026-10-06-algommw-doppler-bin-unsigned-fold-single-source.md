---
id: algommw-doppler-bin-unsigned-fold-single-source
type: fact
status: validated
scope: project:algommw-plus
domain: signal-processing
tags: [algommw, algommw-plus, doppler, unsigned-bin, fold, single-source, signal-processing]
triggers:
  - "在 algommw / algommw-plus 里读或移植 usDopplerBin 字段，准备当速度/有符号值用"
  - "TDM 点云速度折算或绘图时，速度轴只有半边、负速度缺失（失败信号）"
  - "TDM/DDM 共用一段 code path，要确认 doppler bin 折号该走哪套规则"
  - "找 algommw 的 doppler bin 折号/折叠实现位置（想找单源）"
  - "把 Python signed_velocity 折号逻辑移植到 C/C++ 或套到 DDM profile 上"
created: 2026-10-06
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3e5-15b2-7475-af70-368d44d89875
last_verified: 2026-10-06
superseded_by: null
schema_version: 1
related: [algommw-cluster-mode-off-per-cell-points, algommw-waveform-config-struct-location, narrow-int-index-field-wraparound-silent]
---

# `usDopplerBin` 是无符号 fft bin：有符号折号是独立单源步骤，TDM/DDM 语义不同

**主张**：algommw 系（含 algommw-plus）的 `Point_t.usDopplerBin` 是**无符号 fft bin**（`uint16_t`，`core/include/core/types/radar.h:75`，紧邻 `usRangeBin`），不是速度、也不是有符号 bin。把 bin 折成有符号是**另一步**，折号规则单源在 `lWaveformSignedBin( uint32_t ulBin, uint32_t ulNumBins ) -> int32_t`（`core/include/core/types/waveform.h:73`），`cfar.c:680` 注释亦明说「折号规则单源在 lWaveformSignedBin」。**TDM** 的 `usDopplerBin` 由驱动层折成有符号；**DDM** 的 bin 是**未展开的基带 bin**（两条同在 `PLAN.md:458`）。Python 侧 `pipeline.signed_velocity()` 是 **TDM 专用**，不能当通用折号套到 DDM 上。

**为什么**：字段名带 "doppler"、类型又是无符号窄整型，看着就像速度。P1 把 Python 侧速度轴/绘图折到 C++ 时，最容易直接 `(int)usDopplerBin` 或复用 TDM 折号去处理 DDM——结果半边速度丢失、或 DDM 点云速度整体偏一个 fold 周期，而且全链路静默无报错。

**证据**（会话切片，命令 ↔ 结果逐字）：

- 字段类型：`grep -n "usDopplerBin" core/include/core/types/radar.h` → `75:    uint16_t usDopplerBin; /* CFAR: doppler bin 索引 */`（74 行是 `uint16_t usRangeBin`）。
- 折号单源签名：`grep -rn "lWaveformSignedBin\|SignedBin" --include=*.c --include=*.h core/` → `core/include/core/types/waveform.h:73:int32_t lWaveformSignedBin( uint32_t ulBin, uint32_t ulNumBins );`
- 单源注释（旧仓 algommw）：`grep -n "lWaveformSignedBin" core/src/dpu/cfar/cfar.c …` → `core/src/dpu/cfar/cfar.c:680:                /* doppler bin 折叠到有符号速度(折号规则单源在 lWaveformSignedBin) */`。
- TDM/DDM 分野：`grep -n "usDopplerBin\|折号\|折成\|零频\|fftshift" PLAN.md PLAN.v1.md docs/adr/*.md` → `PLAN.md:458:- TDM \`usDopplerBin\` 是**无符号 fft bin**（驱动层折成有符号）；DDM 的 bin 是**未展开的基带 bin**；`
- Python 侧限定：`grep -n "signed_velocity\|def _extract" -A6 python/radar_viz/pipeline.py` → `52:def signed_velocity(dop_bins, n_dop: int, step: float):` / 下一行 docstring：`"""多普勒 bin → 有符号速度(m/s)。**TDM 专用**:core 的 usDopplerBin`；`python/radar_viz/ui/workbench.py:970` 注释亦称「居中 bin 的折号规则与 RD 图/速度轴单源」。
- DDM 有独立分支：`sed -n '265,290p' core/src/chain/chain.c` → `if( pxChain->eMod == eModDdm ) { … ulPerSub = pxChain->xWave.ulNumDopplerCh…`（DDM 的 doppler 维度另算子带）。

**边界 / 反例**：

- 「驱动层折成有符号」是 `PLAN.md:458` 的**方案断言**，本次只核到 core 侧单源函数的签名与调用点注释；P0 的 algommw-plus 里还没有 driver 层目录（切片 `find … -type d -name '*driv*'` 无命中）。谁调 `lWaveformSignedBin`、在链路哪一级调，本次未证实——别把「单源函数存在」读成「驱动已经这么折了」。
- `radar.h` 60–90 行那段 `⚠ 是 uint8_t ⇒ 子带数上限 256` 讲的是**另一个字段**（子带/fold 计数），不是 `usDopplerBin`（它是 `uint16_t`）的宽度说明，别混用。
- DDM「未展开基带 bin」取自 `PLAN.md:458` 断言加 `chain.c` 的 DDM 分支；未逐帧验证展开逻辑，移植前按手头 profile 再核一遍。

**失败信号**：

- 速度轴/绘图只出半边（负速度缺失），但数据里明明有远离/靠近目标。
- 把 `pipeline.signed_velocity` 或 TDM 折号逻辑套到 DDM profile（`eModDdm`）上。
- 在 DDM 点上直接拿 `usDopplerBin` 与 `numDopplerChirps/2` 比大小判符号。
