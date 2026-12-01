---
id: module-split-ast-symbol-parity-check
type: lesson
status: validated
scope: global
domain: python-refactor
tags: [python, ast, refactor, package-split, symbol-parity]
triggers:
  - "把上千行的单文件 Python 模块拆成包，准备删掉旧文件并改所有 import"
  - "拆分后 tests/ 或 tools/ 报 ImportError / cannot import name（失败信号：符号在搬运中丢了）"
  - "想机械证明拆分前后顶层符号一个没少，而不是只跑一遍测试就算数"
  - "旧模块有几十个模块级常量（DISPLAY_*_RANGE_M、*_COLOR_U8），不确定分别落到哪个新模块"
  - "调用方用 `import <module> as v` 再取属性（v.PointCloudViewer），要确认属性面没变"
created: 2026-12-01
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23099-e41a-7566-996b-670dac75c167
last_verified: 2026-12-01
superseded_by: null
schema_version: 1
related: [2026-07-27-git-mv-bulk-verify-byte-identical-renames, library-swap-check-symbol-delta-against-consumer-imports]
---

拆模块后要用 AST 做一次符号面平账，而不是靠"测试全绿"判断没丢东西：先 `ast.parse` 旧文件取出顶层 `def`/`class`/常量名作为全集，再对新包各模块取并集，差集必须为空。

为什么：本会话把 `mmwave_pointcloud_viewer.py` 拆成 `mmwave_viewer/ui/main_window.py` + `mmwave_viewer/cli.py`，用一段 `python3 - <<'PY'`（`import ast` + 自定义 `names(source)`）对账，输出 `original names: 59 main names: 49 cli names: 10 missing from new: [] added in main: [] added in cli: []` —— 49+10=59 正好平账；同一脚本对每个搬运文件逐条打印 `mmwave_uart_parser.py -> mmwave_viewer/protocol/parser.py  missing=[]`。差集为空才是"可删旧文件"的判据。

关键点（只对函数名会对不上）：
- 模块级常量也是契约：`DISPLAY_X_HALF_RANGE_M` / `DISPLAY_Y_MAX_RANGE_M` / `DISPLAY_Z_HALF_RANGE_M` / `HARDWARE_POINT_COLOR_U8` / `OFFLINE_DOA_*` 都被 `tests/` 直接 import，常量不在 `def`/`class` 里，漏掉就出"测试收集期 ImportError"。
- 反向也要查：先 `ast.parse` 消费方（`test_*.py`、`tools/*.py`）取出它们 import 的名字，得到"真实被依赖的符号清单"，再和旧模块全集求交，才知道哪些名字删了会立刻炸。
- `import mmwave_viewer.ui.main_window as v` 这类别名 + 属性访问（`v.configure_qt_opengl`、`v.PointCloudViewer`、`v.feed_frame`）等价于 `from ... import`，对账时按"该模块必须导出这些名字"处理。

边界：AST 只比名字，不比签名/语义；重命名但保留旧名 alias 也能过账。它挡的是"搬运时漏搬/漏导出"，不挡"搬过去行为变了"——后者仍需测试。

证据：`original names: 59 main names: 49 cli names: 10 missing from new: []`；逐文件映射行 `missing=[]`；消费方名字清单 `test_mmwave_pointcloud_viewer.py ['DISPLAY_X_HALF_RANGE_M', 'DISPLAY_Y_MAX_RANGE_M', 'DISPLAY_Z_HALF_RANGE_M', 'HARDWARE_POINT_COLOR_U8', 'OFFLINE_D...]`。
