---
id: offscreen-cannot-build-gl-view-use-cocoa-noshow
type: bullet
status: validated
scope: global
domain: pyqtgraph
tags: [pyqtgraph, opengl, offscreen, cocoa, 测试]
triggers:
  - "QT_QPA_PLATFORM=offscreen 下 GLViewWidget / QOpenGLWidget 创建失败或渲染为空"
  - "要在无头环境验证 OpenGL 视图到底画没画出东西"
  - "离屏 GUI 测试里 3D 视图需要降级为二维投影或提示文字"
  - "macOS 上想不上屏截图 GL 视图（失败信号：grab() 得到全黑）"
created: 2026-10-16
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: capture-2026-10-16-06-16-05-134-mowz
last_verified: 2026-10-16
superseded_by: null
schema_version: 1
related: [cocoa-platform-verify-gl-render-errors, pyqtgraph-gl-textitem-blank-in-grab-use-overlay]
---

# 离屏（offscreen）平台建不了 GL 视图：测 OpenGL 要 cocoa + WA_DontShowOnScreen + renderToArray 取像素

PySide6/pyqtgraph 的 OpenGL 视图（GLViewWidget/QOpenGLWidget）在 QT_QPA_PLATFORM=offscreen 下建不了；macOS 上测 GL 用 cocoa 平台 + setAttribute(WA_DontShowOnScreen) 不上屏 + widget.renderToArray((w,h)) 取像素，比较有点/清空点两次渲染确认确实画出。离屏 GUI 测试里 GL 视图应降级为提示文字、二维投影照常。（ccm 点云视图，2026-10-16）
