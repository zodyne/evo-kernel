---
id: dead-code-ref-scan-must-cover-tests-and-archive-docs
type: lesson
status: validated
scope: global
domain: code-audit
tags: [dead-code, git-grep, reference-scan, python, tests, docs-archive, audit-scope]
triggers:
  - "审计 Python 仓库（lib/ + tests/py 探针 + docs/archive）里的私有 helper 或脚本，准备把『生产目录里没有调用点』当成死代码"
  - "只在 lib/ 或 python/viz 下 grep 过就给出『该 helper/脚本零引用，可删』的结论（失败信号）"
  - "待删脚本可能被 tests/ 下的探针 import 着，或被归档文档里的命令行示例引用着"
  - "交付只读清理审计报告，要写清引用扫描覆盖了哪些目录、哪些命中落在审计范围之外"
  - "归档/删除一个 viz 辅助脚本前，docs/archive 里仍留着指向它的运行命令（失败信号：归档记录留下不可执行路径）"
created: 2026-12-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23f93-8147-757e-98d6-c890402278b6
last_verified: 2026-12-04
superseded_by: null
schema_version: 1
related: [pyflakes-absent-ast-unused-code-check, scoped-rename-whole-repo-stale-ref-grep, retire-doc-scan-residual-refs]
---

# 判 helper/脚本死代码：引用扫描要覆盖 tests/ 与 docs/archive，不能只看生产目录

## 主张

在「lib + 探针脚本 + 归档文档」共存的仓库里判某个 helper 或脚本是否可删，引用检索的范围必须是**全仓**（`git grep` 到 `.`，只排除任务明确不复审的目录），而不是只扫它所在的生产目录。本次审计的两次实测命中都落在生产目录之外：脚本被 `python/tests/py` 里另一个探针 `import`，命令示例被 `docs/archive/*.md` 引用。因此「生产目录里零引用」只能推出「生产目录里零引用」；结论要显式写成「**范围内**只有定义」，并把范围外命中单列，而不是写成「无人引用，可删」。

## 为什么

- **生产目录不是引用全集**：探针之间会互相 import（`captureuiv23.py` → `guiprobe`），这类依赖不经过包入口，只在 tests 目录里可见。
- **归档文档也是消费者**：`docs/archive/*.md` 里留着可复制的运行命令（`python3 python/viz/perf.py ...`、`QT_QPA_PLATFORM=cocoa ... captureuiv23.py ...`）。删掉脚本后这些命令变成不可执行路径，属于「文档—代码」断链，而它不会在 `git status` 或任何构建里报错。
- 两种命中都不出现在 lib 侧，所以「只扫 lib」的判据天然看不见它们；错判的形式不是报错，而是**结论过宽**。

## 证据（本会话切片，命令 ↔ 结果逐字）

1. 探针之间的引用只存在于 tests 目录：
   `$ git -C /Users/zodyne/Dev/algommw grep -n -I -E 'guiprobe|uiprobe|captureuiv23|import_module\(|spec_from_file_location\(|__import__\(' -- python/viz python/tests/py`
   ↳ `python/tests/py/captureuiv23.py:22:import guiprobe as probe` —— `guiprobe.py` 的消费者是另一个探针，不在 `python/viz` 里。
2. 归档文档引用 viz 脚本：
   `$ git -C /Users/zodyne/Dev/algommw grep -n -I -E '\bperiod_color\b|viz/perf\.py|\bcaptureuiv23\b' -- . ':!.claude' ':!core' ':!bench' ':!python/bench' ...`
   ↳ `docs/archive/oldcompass.md:170:- python3 python/viz/perf.py "" 40 --profile-dir profiles/afm761`
   `$ git grep -n -I -e period_color -e captureuiv23 -e gl_world -e 'wait_until(condition' -- . ':!.claude' ':!core' ...`
   ↳ `docs/archive/uiupgrade.md:80:   QT_QPA_PLATFORM=cocoa /opt/homebrew/bin/python3.14 python/tests/py/captureuiv23.py /pri...`
3. `docs/archive` 是仓内受跟踪目录，不是外部残留：
   `$ git ls-files -- README.md docs/README.md python/pyproject.toml '*pytest*' .github .gitignore 'docs/archive/*'`
   ↳ `.gitignore` / `README.md` / `docs/archive/README.md` / `docs/archive/afm761_integration_study.md` / `docs/archive/ccmextensionaudit.md` / …
4. 收尾结论本身带了范围限定（不是「无人引用」）：
   末条 assistant：`建议清理 3 项，无需改数值或算法：1. 删除解耦旧视图的无调用 helper。python/viz/ui/views/decouple.py:55,1063,1126 的 period_color、_render_motion、_render_ring 在范围内均只有…`

## 边界 / 反例

- 本切片**没有**出现「把 `guiprobe.py` / `perf.py` 提名为待删候选后被 grep 救回」的过程；本条证据只确立「引用位置在这两个目录」，不声称发生过一次真实误删。
- `docs/archive` 里的命中是**历史性命令示例**，不等于活消费者：删脚本时可以选择同步改归档说明或改用 `git show <sha>:<path>` 指针，但必须先看见命中再决定，不能默认它不存在（分诊办法见 related 的 `retire-doc-scan-residual-refs`）。
- 全仓 grep 的排除项必须是任务明确划出的范围（本次是 `core`、`bench`、`python/bench`、`.claude`）；排除项本身也要写进报告，否则「全仓」是假的。
- 本条只规定**引用扫描范围**；候选如何产生（AST 列未引用符号、`grep -c == 1`）见 related 的 `pyflakes-absent-ast-unused-code-check`，它是候选生成器，不能替代本条的跨目录引用核查。
- 反向噪声：全仓宽模式 grep 会命中字符串常量与无关标识（例如 `captureuiv23.py:521` 的 `print("V23_CAPTURE_OK ...")` 只是输出串）；命中要按「import / 调用 / 文档命令 / 字面量」分类后再用。

## 失败信号

- 报告写「该 helper 无引用」，但引用检索只跑过 `python/viz`（或只跑过 `grep -c <name> <所在文件>`）。
- 待删脚本在 `python/tests/py` 里被别的探针 import，却进了删除清单。
- 删完脚本后 `docs/archive/*.md` 仍留着指向它的可复制命令，而报告没提这件事。
- 结论没有区分「范围内零引用」与「全仓零引用」。
