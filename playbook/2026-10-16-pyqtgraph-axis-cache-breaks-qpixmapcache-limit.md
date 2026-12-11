---
id: pyqtgraph-axis-cache-breaks-qpixmapcache-limit
type: bullet
status: validated
scope: global
domain: pyqtgraph
tags: [pyqtgraph, cache, retina, 性能, axisitem]
triggers:
  - "pyqtgraph 回放卡顿、轴刻度渲染耗时异常，但数据量并不大"
  - "AxisItem 开了 DeviceCoordinateCache，同时开了网格"
  - "Retina（2×）下 pyqtgraph 帧率明显低于外接屏"
  - "每帧 autoRange 导致轴每帧重绘全部刻度文字"
created: 2026-10-16
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: capture-2026-10-16-04-31-46-216-puv3
last_verified: 2026-10-16
superseded_by: null
schema_version: 1
related: [pyqtgraph-downsampling-clips-tiny-scale-data]
---

# AxisItem 开 DeviceCoordinateCache + 网格 + Retina 会撞破 QPixmapCache 10 MB 上限：缓存被反复挤掉，等于没缓存

Qt/pyqtgraph 回放卡顿：AxisItem 开 DeviceCoordinateCache 后若开了网格，缓存位图覆盖整个数据区，Retina(2×) 下单根数 MB，超过 QPixmapCache 默认 10 MB 上限被反复挤掉，等于没缓存；需 QPixmapCache.setCacheLimit(512*1024) 且首帧后锁定坐标范围(每帧 autoRange 会让轴每帧重绘全部刻度文字)。另：PySide6 C++ 绘制不释放 GIL，会把后台 numpy 处理线程拖慢 3-4 倍。实测 ccm 项目 2× 缩放 17→48 帧/s、主线程占用 92%→68%、后台单帧 53→13 ms。2026-10-16。
