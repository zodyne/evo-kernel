---
id: clang-format-sweep-corrupts-python
type: lesson
status: candidate
scope: global
domain: tooling
tags: [clang-format, python, batch-format, syntax-check, mixed-repo]
triggers:
  - "在多语言仓库（C/C++ + Python）里跑 clang-format -i 批量格式化"
  - "clang-format 的输入文件列表来自 git diff / find 全目录，可能混入 .py（失败信号）"
  - "Python 文件报 IndentationError / expected an indented block，且没有手工改过（失败信号）"
  - "C 格式化提交里混进 .py 文件改动"
  - "批量格式化跑完准备直接提交"
created: 2026-10-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:56a5d599-ed79-46bb-9192-d0243f2ff58e
last_verified: 2026-10-08
superseded_by: null
schema_version: 1
---

# clang-format 批量扫描会误伤 .py：格式化后必须做 Python 语法检查并从 HEAD 恢复

**主张**：clang-format 的输入一旦包含 `.py`（例如文件列表来自 `git diff --name-only` / `find` 全目录），它会按 C 系语言处理这些文件并把 Python 测试文件破坏成语法错误。C 侧格式化应为 `.c` / `.h` 显式限定 `-name`，Python 侧格式交给 black / isort；批量格式化后必须对全部 `.py` 跑语法检查，误伤文件直接从 HEAD 恢复。

**证据（本会话命令 ↔ 结果）**：
- 语法检查抓到破坏：`语法错误: python/tests/py/testbench.py 47 expected an indented block after function definition on line 46`（同批还有其它 python 文件）。
- 定位与回退：`echo "被 clang-format 误处理的 .py(在 core/ 或 python/tests 下的改动文件):"; git diff --name-only -- core python/tests | grep -v "\.[ch]$"` → `被 clang-format 误处理的 .py(在 core/ 或 python/tests 下的改动文件): python/tests/py/testbench.py python/tests/py/testboards.py pytho...`；随后恢复为 HEAD 版本。
- 收口提交：`style(py): 固定 isort/black 配置并全仓库规整`。

**边界 / 反例**：
- 正确用法的对照：同一会话里 `find core bind tests \( -name "*.c" -o -name "*.h" \) -exec clang-format -i --style=file {} +` 只吃 C 文件，没有出问题——病根在文件列表，不在 clang-format 本身。
- 语法检查只能抓「文件被破坏」；`.py` 被 C 风格重排但不报语法错的情况（如 import 顺序变化）不一定被它发现，所以更稳的是从源头限定扩展名。
- 恢复靠 git 未提交的 HEAD 版本；若误伤发生在已提交之后，则需要从上一个好提交取回，成本更高。
