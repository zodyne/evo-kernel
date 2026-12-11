---
id: verify-absence-print-explicit-negative
type: lesson
status: validated
scope: global
domain: shell-scripting
tags: [verification, absence, awk, empty-output, grep]
triggers:
  - "卸载 / 迁移 / 删除收尾，要写一条『它已经不存在了』的验收命令"
  - "验收命令是 grep 过滤形态，无命中时什么也不打印，只好拿空输出当通过（失败信号）"
  - "报告里要给出『已清除』的凭据，却只有一条没有输出的命令"
  - "同一条过滤命令前后两次跑，一次空一次有输出，分不清是状态变了还是没匹配上"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a25969-8c8e-7638-b41f-3f63ccd48fcd
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [evo-distill-dry-run-silent-live-session, checker-positive-control-or-negative-void, curl-max-time-timeout-empty-looks-like-no-match]
---
判"某物已不存在"的验收命令必须**在无命中时自己打印一句显式结论**，否则空输出无法区分「真没有」和「没匹配上 / 命令半路失败」，报告里也就没有可引用凭据。

```sh
sfltool dumpbtm 2>&1 | awk 'BEGIN{RS="\n[[:space:]]*\n"; ORS="\n\n"} tolower($0) ~ /<bundle id>|<app>\.app/ {print; found=1} END {if (!found) print "No <App> login/background records"}'
```
有记录 → 打出记录块；没有 → 打出 `No NotchBlack login/background records`。两种情况都有输出，验收句可以直接抄进结论。

**证据**：本会话卸载收尾正是这条命令，输出 `No NotchBlack login/background records`，成为"登录项已清"的唯一硬凭据（对比同一会话里 `rg -C 4` 那次过滤，只有碎片行、既不能当有、也不能当无）。

**边界**：这条只管"无命中可读"，不管"命中是否可信"——过滤器本身可能是假的（`grep` 词写错、路径被截断），那类问题要用阳性对照打，见 `checker-positive-control-or-negative-void`；管道上游超时被吞成空输出，见 `curl-max-time-timeout-empty-looks-like-no-match`。三者叠加才算完整验收：上游失败可见 + 无命中显式打印 + 阳性对照成立。
