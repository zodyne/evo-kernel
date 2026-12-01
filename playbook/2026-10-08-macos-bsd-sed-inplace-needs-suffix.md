---
id: macos-bsd-sed-inplace-needs-suffix
type: playbook
status: validated
scope: global
domain: macos
tags: [macos, bsd, sed, in-place, cli]
triggers:
  - "在 macOS 上跑 sed -i 's/a/b/' file 想原地改文件"
  - "sed 报 undefined label / 文件没被改动，反而出现怪名字的备份（失败信号）"
  - "把 Linux 脚本里的 sed -i 原样搬到 macOS 执行"
  - "批量文本替换的脚本在 Linux 正常、macOS 静默没改到目标文件"
created: 2026-10-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:f2f8911a-7432-4ac8-a0bc-e679b1d7e919
last_verified: 2026-10-08
superseded_by: null
schema_version: 1
---

# macOS BSD sed 的 `-i` 需要显式后缀参数，裸 `-i` 会把脚本/文件参数错位

**主张**：macOS 自带 BSD sed 的 `-i` 要跟一个备份后缀参数；照 Linux 写 `sed -i '/pattern/d' file` 时，sed 把 `/pattern/d` 当成后缀、把 `file` 当成 sed 脚本执行，报 `undefined label '…'` 之类的怪错，目标文件**不会被编辑**。macOS 上做原地替换要用 BSD 兼容写法（带上后缀参数，或用 Python 等工具替换），不能直接搬 Linux 写法。

**证据（切片命令 ↔ 结果）**
- 命令：`sed -i '/^    from PySide6 import QtGui$/d' tests/_ui_smoke.py && python3 -m pytest -q tests test_ccm_ddm_sim.py`。
- 结果：`sed: 1: "tests/_ui_smoke.py": undefined label 'ests/_ui_smoke.py'`——文件路径被 sed 当成脚本，其中 `t` 之后被解析成 label；目标文件未被改动。
- 改用 Python 原地替换成功：`s=s.replace("    from PySide6 import QtGui\n","",1)` → 随后 `… 37 passed in 19.98s`。

**边界 / 未验证**
- 本切片只包含"裸 `-i` 失败 → 改用 Python 成功"两条记录；BSD 兼容写法的实际运行结果未在本切片出现（写法来自 BSD sed 语义文档，未在本会话跑过）。
- 本次失败挂在 `&&` 链上、退出非零，目标文件未被改动；未验证的写法不留"改了一半"的风险由后续命令的退出码兜住。
