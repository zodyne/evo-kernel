---
id: sfltool-dumpbtm-filter-blocks-not-context-lines
type: lesson
status: validated
scope: global
domain: macos
tags: [macos, sfltool, dumpbtm, awk, grep-context]
triggers:
  - "要从 sfltool dumpbtm 里翻某条登录项/后台项记录，习惯性加 rg/grep -C 4 取上下文"
  - "dumpbtm 的 grep 输出全是 Developer Name / Type / Flags / Disposition 这类字段行，看不到记录头和 UUID（失败信号：无法判断字段属于哪条记录）"
  - "要判断某个 bundle id 是否还注册在 BTM，需要拿到完整记录而不是字段碎片"
  - "同一份 dumpbtm 里条目很多，按 bundle id / app 名过滤后结果对不上"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a25969-8c8e-7638-b41f-3f63ccd48fcd
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [macos-login-item-removal-needs-gui-ax-not-sfltool]
---
`sfltool dumpbtm` 的输出是**空行分隔的记录块**（每块以 `#<n>:` + `UUID:` 开头，块内是 Developer Name / Type / Flags / Disposition 等字段）。用 `rg -C 4` 取上下文只会拿到字段碎片，**把字段从记录上剥下来**，无法归因；正确姿势是按空行分块过滤：

```sh
sfltool dumpbtm 2>&1 | awk 'BEGIN{RS="\n[[:space:]]*\n"; ORS="\n\n"} tolower($0) ~ /local\.notchblack|notchblack\.app/ {print}'
```

**证据**：本会话先跑 `sfltool dumpbtm 2>&1 | rg -i -C 4 'local\.notchblack|NotchBlack\.app|permission denied|not per…'`，输出只剩字段行（`Developer Name: (null) / Type: app (0x2) / Flags: [ ] (0) / Disposition: [e…`），既没有 `#N` 也没有 UUID，说不清是哪条记录；换成上面的 awk 块过滤后立刻拿到完整块 `#24: UUID: F46FF7C1-3B53-4BD7-BFE5-42C18DF6784A …`。

**边界**：`rg -C` 不是不能用，而是**不能用来判存在性/归属**——它适合在已知记录块内看字段；要判"某 bundle id 是否还注册"，块过滤器是唯一能给出可引用结果的形态（收尾验收也复用同一条命令，见 related）。
