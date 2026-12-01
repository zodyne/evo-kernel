---
id: cross-repo-import-no-bytecode-write
type: playbook
status: validated
scope: global
domain: python
tags: [python, pyc, sys-path, cross-repo, parity-test, read-only]
triggers:
  - "用 sys.path.insert 把另一个仓库的包导进当前进程做对拍/对照实验"
  - "对拍后发现对方仓库出现 __pycache__/.pyc 被改动（失败信号）"
  - "只读审查别人的活工作树，要求运行后不留任何磁盘痕迹"
  - "parity 测试靠路径指向兄弟仓库，收尾要证明源仓未被写"
created: 2026-10-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:f2f8911a-7432-4ac8-a0bc-e679b1d7e919
last_verified: 2026-10-08
superseded_by: null
schema_version: 1
---

# 跨仓库导入对拍前设 `sys.dont_write_bytecode = True`，并在事后核验对方仓库零写入

**主张**：用 `sys.path.insert` 把另一个仓库的包导入本进程做对拍时，在导入前设 `sys.dont_write_bytecode = True`，跑完再核验对方仓库确实没被写：查 `__pycache__` 里 .pyc 的 mtime 是否老于本次运行、`git -C <对方仓库> status --short` 是否仍是原先那批改动。

**为什么**：对拍是只读实验，但 Python 导入会在对方仓库落 .pyc。把"不写对方仓库"当纪律执行、再用 mtime + git status 把纪律变成可核验的证据，收尾时才能说"本仓改动与对方仓库无关"。

**证据（切片命令 ↔ 结果）**
- 对拍命令先落纪律行：`python3 - <<'EOF'` … `sys.dont_write_bytecode = True  # 不要往对方仓库写 .pyc`，随后 `sys.path.insert(0, '/Users/zodyne/Dev/afm761_modular')`。结果为 `cube shape (256, 4, 128, 6) (256, 4, 128, 6) max rel diff 4.54350944281266e-16 tx_phase theirs [0, 1, 2, 3] ours …`。
- 事后核验 ①：`stat -f '%Sm %N' -t '%m-%d %H:%M' afm761/__pycache__/*.pyc` → `pyc 最新修改时间（现在是 10-06 15:28）: 10-06 14:17 afm761/ui/__pycache__/widgets.cpython-314.pyc`——最新 .pyc 早于对拍运行时刻约 1 小时，本次没写。
- 事后核验 ②：`git -C /Users/zodyne/Dev/afm761_modular status --short` 与对拍前一致，仍是那 4 个已有改动（`M afm761/cli.py M afm761/config.py M afm761/outputs.py M afm761/pi…`）。

**边界 / 未验证**
- 本次没有做"去掉 `dont_write_bytecode` 那一行"的反向对照，因此不能断言当时不加就一定会写 .pyc；本条记录的是"纪律 + 事后核验"这套可复用做法，以及它在本次奏效的观测。
- `sys.dont_write_bytecode` 只作用于当前解释器进程。切片里对拍是同一进程内的 heredoc；若改走子进程（子 pytest、`python -m …`），本切片没有留下该路径的核验记录。
