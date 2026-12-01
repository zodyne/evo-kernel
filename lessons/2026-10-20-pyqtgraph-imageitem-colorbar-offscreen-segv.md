---
id: pyqtgraph-imageitem-colorbar-offscreen-segv
type: lesson
status: candidate
scope: global
domain: pyside6
tags: [pyqtgraph, offscreen, colorbar, imageitem, segv, qgraphicsitem]
triggers:
  - "PySide6 6.11 + pyqtgraph offscreen 绘制 QGraphicsObject 时 SIGSEGV / rc=139"
  - "ImageItem 没有挂 ColorBarItem，离屏截图/探针崩溃"
  - "GUI 探针在加切片/色条后段错误，旧视图正常"
  - "offscreen 渲染崩溃但 pytest / import 全绿"
  - "要在无显示环境给 pyqtgraph 图像加色条/切片标注"
created: 2026-10-20
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:98dd5861-1cb3-4856-9d6b-85a81856522f
last_verified: 2026-10-18
superseded_by: null
schema_version: 1
related: [pyside6-interpreter-exit-segv-os-exit, pyqtgraph-surface-vertex-math-decouple-from-gl, cocoa-platform-verify-gl-render-errors]
---

# pyqtgraph 离屏：ImageItem 未挂 ColorBarItem 时绘制 QGraphicsObject 会 SIGSEGV

**主张**：在 PySide6 6.11 + pyqtgraph 的 `QT_QPA_PLATFORM=offscreen` 环境里，`ImageItem` 没有挂 `ColorBarItem` 时，绘制 `QGraphicsObject` 会 SIGSEGV；同一视图把 `ColorBarItem` 加回去即恢复正常（`rc=0` / `PROBE_OK`）。CCM 测角屏改为上/右切片时实测两次：旧视图去掉色条、新视图无色条都崩，加回色条通过。

**为什么**：这是会话 A/B 得到的经验性规避，不是对 pyqtgraph 内部机制的完整解释——切片只证明“无色条 → 崩溃、加回色条 → 不崩”的相关性。实际排查时先按这个组合规避，再谈根因；不要把它扩成“所有 ImageItem 都必须挂色条”。

**证据（切片命令 ↔ 结果）**：
- 会话 capture 原文：`PySide6 6.11 + pyqtgraph 离屏（offscreen）：ImageItem 没有挂 ColorBarItem 时，绘制 QGraphicsObject 会 SIGSEGV；同一视图加回 ColorBarItem 即正常。ccm 测角屏改为上/右切片时实测两次（旧视图去掉色条、新视图无色条都崩，加回色条通过）。` → `inbox/capture-2026-10-18-04-02-27-562-wt9g.md`。
- `python3 tests/gui/_gui_probe.py real_chain /tmp/ccm_after` → `rc=139`（SIGSEGV）；变体 `A_image_only rc= -11 doa= False`。
- 恢复旧视图 / 加回色条后：`rc=0 ... PROBE_OK screen_dec.png screen_doa.png`；随后 `real_chain` 全屏 `rc=0 ... PROBE_OK results.png screen_cfar.png screen_ddma.png screen_dec.png ...`。
- 同一会话在崩溃前 `tests/unit` 47 个用例全绿、GUI 模块 `imports ok`，说明单测/导入不能替代离屏渲染探针。

**边界 / 反例**：
- 只在 PySide6 6.11 + pyqtgraph offscreen、CCM `angle_spectrum` 视图验证；on-screen、其他 pyqtgraph 版本、其他 `ImageItem`/`QGraphicsObject` 组合未验证。
- 不要因为这条就给所有 `ImageItem` 强挂 `ColorBarItem`；先看是否在离屏绘制 `QGraphicsObject` 且崩溃。
- 与 `pyside6-interpreter-exit-segv-os-exit`（解释器退出/析构时崩溃）不同：本条是绘制期崩溃；与 `pyqtgraph-surface-vertex-math-decouple-from-gl`（GLSurfacePlotItem 的 3D 崩溃）也不同。

**失败信号（未来命中即该想起本条）**：
- offscreen 探针 `rc=139` / `-11`，但 pytest、import、逻辑断言全绿。
- 新增的切片/色条/标注视图一渲染就崩，旧视图正常。
- 崩溃栈落在 Qt 绘制回调/lambda，而不是 Python 业务代码。
