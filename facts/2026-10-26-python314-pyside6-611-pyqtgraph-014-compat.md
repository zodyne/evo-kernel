---
id: python314-pyside6-611-pyqtgraph-014-compat
type: fact
status: validated
scope: global
domain: python-packaging
tags: [python-3.14, pyside6, pyqtgraph, numpy, compatibility, offscreen]
triggers:
  - "在 Python 3.14 上选 PySide6/pyqtgraph 版本，或怀疑新 Python 跑不了 Qt GUI"
  - "看到 PySide6 6.8.x 在 Python 3.14 上安装失败，考虑要不要降 Python（失败信号）"
  - "要确认 PySide6 6.11.0 + pyqtgraph 0.14.0 能否在 offscreen 下构造 GUI 探针"
  - "项目在 Python 3.14.7 上 import PySide6/pyqtgraph 失败或 GUI 探针崩溃（失败信号）"
  - "需要给新机器/CI 固定一组已在本机跑通的 GUI 依赖版本"
created: 2026-10-26
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:3601e633-b6a1-41e6-95c9-7cef7c538b9d
last_verified: 2026-10-26
superseded_by: null
schema_version: 1
related: [pyside6-old-version-fails-on-new-python, pyside6-interpreter-exit-segv-os-exit]
---

# Python 3.14.7 + PySide6 6.11.0 + pyqtgraph 0.14.0 可跑通 offscreen GUI 探针

**主张**：本机 Python 3.14.7 上，PySide6 6.11.0、pyqtgraph 0.14.0、numpy 2.3.4、pytest 9.0.2 可正常导入，基于 pyqtgraph 的 offscreen GUI 探针可多次 exit 0；不要因为 Python 3.14 很新就默认 Qt 绑定不可用，也不要把 6.8.x 的安装失败结论外推到 6.11.0。

**为什么**：PySide6 以绑定特定 CPython ABI 的预编译 wheel 分发。6.8.3 没有 cp314 wheel，在 Python 3.14 上会安装失败；6.11.0 已能在 3.14.7 上导入并运行 pyqtgraph。版本号差一个 minor 就可能决定 wheel 是否存在。

**证据（本会话命令 ↔ 结果）**
- `python3 -c 'import sys, importlib.util; print(sys.version); print({x: bool(importlib.util.find_spec(x)) for x in ("numpy", "PySide6", "pyqtgraph", "pytest")})'` → `3.14.7 ... {'numpy': True, 'PySide6': True, 'pyqtgraph': True, ...}`。
- `python3 -c 'import numpy, PySide6, pyqtgraph, pytest; print(numpy.__version__, PySide6.__version__, pyqtgraph.__version__, pytest.__version__)'` → `2.3.4 6.11.0 0.14.0 9.0.2`。
- 随后多轮 `QT_QPA_PLATFORM=offscreen python3 -m tests.gui_probe` 均 exit 0（含带 `SPC865_PROBE_SCREENSHOT=...` 的截图运行）；`python3 -m pytest -q` 最终 `20 passed`。

**边界 / 反例**
- 本会话没有执行 `pip install`；6.11.0 是环境中已装好的版本，所以本条只证明“已安装组合可导入并跑 offscreen 探针”，不是“`pip install PySide6==6.11.0` 在 Python 3.14.7 上必定成功”。
- “offscreen 探针跑通”只覆盖 2D `PlotWidget`/场景构造路径；PySide6 6.11 + pyqtgraph offscreen 仍有已知的 `ImageItem`/`ColorBarItem` SIGSEGV 场景，也有解释器退出时 SIGSEGV 的另一类问题（见 related），不能外推为所有 Qt/GL 路径都稳定。
- 版本组合是本机快照（2026-10-24 会话）；换 Python patch 或 PySide6/pyqtgraph 版本后应重新跑导入 + 探针。
