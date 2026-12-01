---
id: cli-split-list-ports-column-contract
type: lesson
status: validated
scope: global
domain: cli
tags: [cli, refactor, output-contract, packaging, ports]
triggers:
  - "把 CLI 脚本拆成包模块（如 firmware/flash.py），旧入口脚本留作薄壳"
  - "同一条 `--list-ports` 在新旧入口打出的列数/分隔符不一样（失败信号：旧 2 列、新 3 列）"
  - "下游用 awk/grep 按列解析 CLI 输出，重构后结果被静默错位"
  - "重构后要验收 CLI 输出契约，但手上没有硬件、只能看纯文本子命令"
created: 2026-12-01
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23099-e41a-7566-996b-670dac75c167
last_verified: 2026-12-01
superseded_by: null
schema_version: 1
related: [acceptance-command-path-must-match-file-layout-table]
---

拆分 CLI 时，退出码为 0 不代表输出契约没变：同一个 `--list-ports`，旧脚本打 2 列、新包模块打 3 列，两者 `rc=0`，只看退出码永远发现不了。

为什么：本会话旧入口 `python3 mmwave_pointcloud_viewer.py --list-ports` 输出 `/dev/cu.debug-console\tn/a`、`/dev/cu.RedmiBuds6\tn/a`（每设备 2 列），`rc=0`；包化后新入口 `python3 -m mmwave_viewer.firmware.flash --list-ports` 输出 `/dev/cu.debug-console\tn/a\tn/a`、`/dev/cu.RedmiBuds6\tn/a\tn/a`（每设备 3 列），同样 `rc=0`。说明拆分时把同一段打印逻辑复制成了两份，各自改各自的。随后对 `mmwave_viewer/cli.py` 做替换修正，复跑后两个入口都回到 2 列。

做法：
- 挑不依赖硬件的子命令（`--list-ports`、`--version`、`--diagnose` 的纯文本段）当输出契约门禁：新旧入口**并排跑同一条命令**，对 stdout 逐字 diff（列数、`\t` vs 空格、`n/a` 占位个数）。
- 选定一份作为契约（本次对齐回旧脚本的 2 列），把另一侧改成调用同一份格式化函数，而不是两边各写一遍 `print("\t".join(...))`。
- 注意这类命令的真实输出依赖本机设备枚举（本次是 `/dev/cu.*` 三项），diff 时按行排序或先固定设备列表，避免噪声。

边界：`--diagnose` 之类会打路径/环境信息，跨机器不可能逐字相同，只比对固定字段；退出码 + 列结构是下限，不是全部契约。

证据：旧入口 `... n/a /dev/cu.RedmiBuds6 n/a ... rc=0`；新入口 `... n/a	n/a /dev/cu.RedmiBuds6 n/a	n/a ... rc=0`；修正后复跑两侧均为 `... n/a ... rc=0`。
