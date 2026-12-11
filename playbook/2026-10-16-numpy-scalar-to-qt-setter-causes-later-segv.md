---
id: numpy-scalar-to-qt-setter-causes-later-segv
type: bullet
status: validated
scope: global
domain: pyside6
tags: [pyside6, numpy, segv, qt, 陷阱]
triggers:
  - "PySide6 切屏/切视图就段错误，且没有 Python 回溯"
  - "崩溃栈里出现 QGraphicsViewWrapper::resizeEvent → Sbk_GetPyOverride → func_dealloc"
  - "给 Qt setter 传了 numpy 标量（numpy.bool_ / numpy.int64 / numpy.float32）"
  - "只有 python3 -X faulthandler 才拿得到栈，普通运行直接静默崩"
created: 2026-10-16
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: capture-2026-10-16-09-31-13-916-r8r4
last_verified: 2026-10-16
superseded_by: null
schema_version: 1
related: [python314-pyside6-611-pyqtgraph-014-compat, pyside6-interpreter-exit-segv-os-exit]
---

# numpy 标量直接传给 Qt setter（setVisible(numpy.bool_)）会先 TypeError、再在另一个部件里段错误 —— 先 bool()/int()/float()

PySide6 6.11 + Python 3.14：Qt 虚函数重写（如 ResultView.showEvent 里调到的渲染）抛 Python 异常后，后续另一个部件的虚函数重写查找（QGraphicsViewWrapper::resizeEvent → Sbk_GetPyOverride → func_dealloc）会段错误，表面看是『切屏就崩』且无 Python 回溯。排查：python3 -X faulthandler 拿栈，再把屏拆成部件逐个 show（带数据 / 不带数据）定位，真正的根因是 button.setVisible(numpy.bool) 的 TypeError。规矩：传给 Qt setter 的 numpy 标量先 bool()/int()/float()。（ccm 阶段屏，2026-10-16）
