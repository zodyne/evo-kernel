---
id: pyqtgraph-scatter-brush-must-be-uint8-rgba
type: bullet
status: validated
scope: global
domain: pyqtgraph
tags: [pyqtgraph, color, uint8, scatter, pyside6]
triggers:
  - "pyqtgraph 点云/散点显示成全黑或空心白圈，数据明明有值"
  - "ScatterPlotItem 的 brush / pen 传了浮点 0–1 的 RGBA 数组"
  - "从 matplotlib 迁到 pyqtgraph 后颜色整体变暗变黑（失败信号：同一份 float RGBA 在 matplotlib 正常）"
  - "PySide6 控件把实例属性取名 cursor / lower / upper 之后，控件行为异常或报 method not callable"
created: 2026-10-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: capture-2026-10-05-13-22-39-340-bbpy
last_verified: 2026-10-05
superseded_by: null
schema_version: 1
related: [pyqtgraph-light-bg-additive-blend-washes-out-cloud, pyqtgraph-downsampling-clips-tiny-scale-data]
---

# pyqtgraph ScatterPlotItem 的颜色/笔刷数组必须传 uint8 RGBA：浮点 0–1 会被当 0–255，整片变黑

pyqtgraph 0.14：ScatterPlotItem 的 brush/颜色数组若是浮点 0–1 会被当成 0–255 → 全部变黑（点云显示成空心白圈）。必须传 uint8 RGBA。PySide6 控件里别把实例属性命名为 cursor/lower/upper 这类 QWidget 同名方法（self.cursor=0 会遮蔽 QWidget.cursor()）。ccm_sim 的 UI 重设计里踩的。
