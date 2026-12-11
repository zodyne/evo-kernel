---
id: pyqtgraph-downsampling-clips-tiny-scale-data
type: bullet
status: validated
scope: global
domain: pyqtgraph
tags: [pyqtgraph, downsampling, clipToView, 可视化, 静默失败]
triggers:
  - "pyqtgraph 曲线完全不显示，但数据非空、量级也对（失败信号：无异常无警告）"
  - "快时间轴数据在 1e-6 ~ 1e-5 秒量级，而视图初始范围还是默认 0~1"
  - "开了 setDownsampling(auto=True) 或 setClipToView(True) 之后曲线消失"
  - "想给只有几百个点的曲线降采样，却遇到空白图"
created: 2026-10-16
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: capture-2026-10-16-02-00-06-508-y3is
last_verified: 2026-10-16
superseded_by: null
schema_version: 1
related: []
---

# pyqtgraph 的 setDownsampling(auto) / setClipToView(True) 会在首次自动缩放前把量级差异大的曲线抽空：曲线永不显示且无报错

pyqtgraph 0.14：PlotItem.setDownsampling(auto=True) 或 setClipToView(True) 按当前视图范围裁剪数据；视图初始为默认 0~1，若数据量级不同（如快时间以秒表示 4e-6~2.1e-5）会在首次自动缩放前被抽空，曲线永远不显示且无报错。几百点的曲线不要开这两项；真需要时先 setXRange 再开。2026-10-16 ccm 项目 ADC 波形视图实测。
