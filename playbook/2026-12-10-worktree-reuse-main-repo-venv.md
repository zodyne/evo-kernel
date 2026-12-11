---
id: worktree-reuse-main-repo-venv
type: lesson
status: validated
scope: global
domain: workflow
tags: [git, worktree, venv, python, interpreter, test-runner]
triggers:
  - "用 git worktree add 从主仓拉一个新工作树做改动，准备在里面跑脚本或测试"
  - "新 worktree 里找不到 .venv / node_modules，纠结要不要在里面重建环境（失败信号：/.venv/ 在 .gitignore 里）"
  - "同一套测试在主仓是绿的，在 worktree 里跑却报依赖缺失"
  - "想让 worktree 里的运行结果与主仓可比（同一解释器、同一份依赖）"
created: 2026-12-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a25d58-1c5e-77da-8816-b6b4c987acbe
last_verified: 2026-12-10
superseded_by: null
schema_version: 1
related: [git-worktree-detach-old-baseline, python-test-result-must-name-the-interpreter]
---

# worktree 里没有 `.venv`：直接调主仓解释器绝对路径，不要在新树里重建环境

**主张**：`git worktree add` 出来的新树只带 git 跟踪的文件，`/.venv/` 在 `.gitignore` 里，所以新树里没有虚拟环境。跑脚本/测试时用主仓解释器的绝对路径（本会话 `<main-repo>/.venv/bin/python`），不要在新树里 `python3 -m venv .venv` 重建再装一遍依赖——这样 worktree 与主仓共用同一份依赖，结果可比。

**为什么**：worktree 与主仓共享 `.git` 对象库，但工作区文件是独立的一份；被 ignore 的环境目录不会被复制。共用主仓解释器有两个直接好处：一是零安装成本就能跑测试（本会话在新树里跑 `-m unittest discover` 直接得到 `Ran 105 tests … OK`），二是主仓和新树的测试用的是同一批依赖版本，"在新树里挂了"不会先被怀疑成环境差异。

**边界 / 反例**：

- 只有在分支没改依赖时成立。若 worktree 所在分支动了 `requirements*`/`pyproject.toml`/锁文件，必须在该树里单独建环境，否则跑的是主仓的旧依赖。
- 共用一个 `.venv` 意味着双向影响：在 worktree 里 `pip install` 会改到主仓的环境。
- 要用绝对路径显式指定（`/path/to/main/.venv/bin/python`），不要留一个裸 `python3`——否则容易落到系统解释器上，得到与主仓不同的结果。
- 环境相关的结论（版本、包清单）要写清用的是哪个解释器，别只写"python 跑通了"。

**证据**（session 01a25d58 切片，命令 ↔ 结果）：

- `cd ~/workspace/prism-wt-governance && cat .gitignore` ↳ `/.venv/ /.agent/ /.reports/ /outputs/ .DS_Store __pycache__/`（`.venv` 被 ignore，故新树里没有）
- 建树：`cd /Users/zodyne/prism && git worktree add -b feat/dev-governance ~/workspace/prism-wt-governance feat/batch-import` ↳ `Preparing worktree (new branch 'feat/dev-governance') HEAD is now at 1d0176c …`
- 此后所有在新树里的运行都用主仓解释器：`time ~/prism/.venv/bin/python scripts/dev_audit.py --reports-dir ~/prism/.reports` ↳ `== Dev audit 2026-12-10 == … findings: 333 (高 49 / 中 18…`
- 同一解释器跑测试：`~/prism/.venv/bin/python -m unittest discover -s tests` ↳ `Ran 105 tests in 10.971s  OK`；复跑 ↳ `Ran 105 tests in 8.970s  OK`

**失败信号（未来命中即该想起本条）**：

- 在新 worktree 里 `python3 -m unittest` 报 `ModuleNotFoundError`，而主仓同一套测试全绿。
- 花时间在 worktree 里重建 venv，之后才发现测试结果与主仓不可比（依赖版本不同）。
- 报告里只写"python 跑通了"，没写是哪个解释器。
