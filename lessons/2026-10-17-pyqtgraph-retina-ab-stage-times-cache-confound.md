---
id: pyqtgraph-retina-ab-stage-times-cache-confound
type: lesson
status: candidate
scope: global
domain: performance-measurement
tags: [pyqtgraph, retina, ab-test, profiling, cache, gui]
triggers:
  - 'pyqtgraph/Retina 回放优化 A/B：帧率提升，但各级处理耗时也一起下降'
  - '用同一 profile 脚本对比布局/缓存开关，准备把帧率增益写进 README'
  - 'GUI 性能对照里 read/FFT/CFAR 耗时同步减半，怀疑对照混入了缓存'
  - '想把 17→48 帧/s 的增益归因给某个渲染开关'
  - '第二次跑 profile 明显更快，但只改了渲染参数（失败信号）'
created: 2026-10-17
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:4659f9da-ed5f-494e-9192-782aee490173
last_verified: 2026-10-17
superseded_by: null
schema_version: 1
related: [2026-07-27-pyqtgraph-viewer-lag-is-perframe-python-compute, cocoa-platform-verify-gl-render-errors]
---

# 渲染 A/B 里各级处理耗时也减半，说明对照被缓存/输入污染

## 主张

pyqtgraph 回放做"渲染缓存开关"的 A/B 时，若帧率提升的同时 `read / range_fft / doppler_fft / ddma / cfar` 这些**处理级**耗时也同步下降，就不是纯渲染对照：两轮的输入或缓存条件已经不同。此时不能把帧率增益归因给轴缓存/位图缓存；要么固定输入并清缓存只改渲染开关重跑，要么把结论明确写成"缓存处理后的渲染上限"，不要写成"某个渲染开关提速 2.8×"。

## 为什么

轴缓存、`QPixmapCache`、冻结 autorange 都只影响绘制，不可能让距离 FFT、DDMA 解调、CFAR 变快。处理级耗时同步减半是控制变量失效的硬信号（第二次跑复用了处理结果、换了数据、或缓存了中间量）。不察觉就会把"缓存流水线"的收益写进 README/提交，下次换机器复现不出来。

## 证据（切片命令 ↔ 结果）

- 2× 基线（布局 总览，61 帧）：
  `播放 61 帧用时 3.52 s → 17.3 帧/s  各级中位 ms：read 6.8  range_fft 6.3  doppler_fft 5.2  ddma 13.4  cfar 20.5`
- "C 缓存 + 锁定 + 加大位图缓存"（同为 2×、61 帧）：
  `播放 61 帧用时 1.27 s → 48.0 帧/s  各级中位 ms：read 3.6  range_fft 2.8  doppler_fft 3.1  ddma 3.2`
- 两轮相差 2.8×，但 read 6.8→3.6、range_fft 6.3→2.8、doppler_fft 5.2→3.1、ddma 13.4→3.2 ms 也同步减半——处理链本身变快了，不止绘制。

## 边界

- 如果 C 轮的目的就是"缓存处理结果以隔离渲染"，那 48.0 帧/s 可以作为渲染上限，但不能当作"轴缓存带来的增益"；两种结论要分开写。
- 要证明某个渲染开关的效果：固定同一份输入/布局/帧数，清空处理缓存与 `QPixmapCache`，只切该开关，并同时报告各级耗时；处理级耗时不变才说明对照干净。
- 本条不否定 Retina 2× 下确实存在绘制开销（基线 17.3 帧/s 明显低于非 2× 轮），只否定把这组 17.3→48.0 全部归给渲染缓存。
