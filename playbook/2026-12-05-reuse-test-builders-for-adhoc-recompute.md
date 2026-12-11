---
id: reuse-test-builders-for-adhoc-recompute
type: lesson
status: validated
scope: global
domain: python-testing
tags: [pytest, sys-path, verification, synthetic-data, python]
triggers:
  - "想单独复算 pytest 用例里的某个数值（位姿/方差/阈值）时，准备在临时脚本里把合成场景参数再抄一遍"
  - "临时脚本算出的数与该用例断言/上次运行对不上，怀疑是场景参数或采样间隔抄错（失败信号）"
  - "用例把合成数据构造收在 _observe / _targets / DT 这类模块级私有 helper 里，需要从命令行直接调用它们"
  - "python -c 里 from test_xxx import ... 报 ModuleNotFoundError: No module named 'test_xxx'（失败信号：tests 目录不在 sys.path）"
created: 2026-12-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24029-051d-765d-b149-b2eee16ccba1
last_verified: 2026-12-05
superseded_by: null
schema_version: 1
related: [algommw-python-root-and-entry-syspath]
---

# 命令行复算测试数值时，直接 import 用例里的合成数据构造器，不要在草稿脚本里重抄参数

**主张**：想复算某个 pytest 用例背后的数值时，先 `sys.path.insert(0, "tests")` 再 `from test_xxx import _observe, _targets, DT` 把用例自己的合成场景构造器和采样步长拉过来用，而不是在 `python -c` / 临时脚本里重敲一遍目标轨迹、观测模型和 DT。同一份构造器保证这次复算与用例吃的是同一个场景；重抄一份就等于多了一个可能被抄错的自由度，复算结果与断言对不上时分不清是代码错还是参数抄错。

**证据（切片命令 ↔ 结果）**：
- `PYTHONDONTWRITEBYTECODE=1 .venv/bin/python -c 'import sys; sys.path.insert(0, "tests"); from test_world_odometry import _observe, _targets, DT; from m...'`（切片在此截断）
  ↳ `41.00114664010816 13.016653681783977 0.0306175298878603`

  即：把 `tests/` 插进 `sys.path` 后，从测试模块里 import 出了 `_observe` / `_targets` / `DT` 三个符号（无 ImportError、无 traceback），命令跑到底并打印出三个数。这是"用例私有构造器可以被命令行复用"的直接取证。

**为什么值得记**：仓库里新写的 `tests/test_world_odometry.py` 把场景构造放在以下划线开头的模块级 helper 里（`_observe` / `_targets`）——这类 helper 不在包的导入面上，`from mmwave_viewer... import` 拿不到；但把 `tests/` 目录本身加进 `sys.path` 后，测试模块就是一个普通可导入模块，helper 随即可用。反之若不插 `sys.path`，同一句 `from test_world_odometry import ...` 会直接 ModuleNotFoundError，看起来像"测试文件不存在"。

**边界 / 未验证**：
- 切片截断了 `-c` 的尾部，也没有第二组数或断言作对照，因此本条只主张"复用构造器这条路可行"，**不**主张 `41.0011…` / `13.0166…` / `0.0306…` 是正确值或 golden。
- 只在单文件测试 + 平坦 `tests/` 目录（无 `__init__.py` 的包结构）的情形取证；若测试放在 `tests/<pkg>/` 子包里、或用 conftest fixture（而非模块级函数）提供场景，`sys.path.insert` 的层级和 import 名都要另定，本条未覆盖。
- `_` 前缀 helper 属实现细节，测试模块重构改名即失效；把复算命令当长期脚本用之前先确认这些符号还在。
