---
id: bash-set-e-post-increment-zero-aborts
type: lesson
status: candidate
scope: global
domain: bash
tags: [set -e, errexit, 算术, install.sh, 校验]
triggers:
  - "set -e 脚本在 ((errors++)) / 计数器自增那行莫名退出（失败信号）"
  - "校验函数写了 local errors=0，第一项检查之后就不再执行"
  - "install.sh / verify 脚本的检查计数写法"
  - "要让错误计数在 set -e 下安全累加"
created: 2026-09-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:a84bc6ec-4c91-4232-ad54-913dee7f7bbc
last_verified: 2026-09-28
superseded_by: null
schema_version: 1
related: [rg-count-zero-match-prints-nothing]
---

# set -e 下 ((errors++)) 从 0 自增返回 1，脚本在该行直接中止

## 主张

在 `set -e` 脚本里用 `((errors++))` 累加错误计数，当 `errors` 原值为 0 时，后自增表达式返回旧值 0 → 算术命令的退出状态是 1，`set -e` 立即中止脚本。本切片把 install.sh 的 `verify_configs` 计数写法抽成纯 bash 复现：函数在「第一项检查前 `errors=0`」之后就再没打印后续行，整体失败、外层也随之退出——这正是那份 tmux 校验「形同虚设」的原因之一。安全写法：`errors=$((errors+1))` 或 `((errors++)) || true`（或 `((++errors))` 先自增）。

## 为什么

`((...))` 的退出状态由表达式结果决定，而不是由「有没有发生自增」决定；后自增返回旧值，所以第一次从 0 开始必然返回 1。放在 `set -e` 的函数里，第一项检查就相当于执行了 `false`。这类脚本往往又是在验证「有没有错误」，于是第一个错误就把验证器本身干掉了。

## 边界

- 切片只落了纯 bash 复现的一小段输出（`[函数内] 第一项检查前 errors=0` → 后续行未出现 → `整体：失败`），没有落出 install.sh 的完整函数全文；具体函数名/行号以仓库为准。
- 与「计数为 0 时 rg/grep 无输出」那类 `set -e` 短路不是一回事（见 related），别混。

## 证据（切片命令 ↔ 结果）

- `复现 verify_configs 的计数写法（纯 bash，无 tmux）` → `[函数内] 第一项检查前 errors=0`；`[函数内] 这一行还会执行吗？` 未出现；`整体：失败`；`脚本继续到这里了吗？` 未出现；`外层退出`
- 提交 `c2e594c fix(scripts): install.sh 的 tmux 校验形同虚设 + uninstall.sh 会把备份嵌套进去`
