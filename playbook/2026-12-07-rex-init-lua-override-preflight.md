---
id: rex-init-lua-override-preflight
type: lesson
status: validated
scope: global
domain: cli-tooling
tags: [rex, config, init-lua, override, diagnostic]
triggers:
  - "rex 行为与文档/预期不符，先要排除本地配置覆写"
  - "找不到 Rex 的自定义 bindings / modes / actions 是从哪来的"
  - "排查 rex 前要一条命令确认本机有没有覆写配置"
  - "REX_CONFIG / XDG_CONFIG_HOME 是否被设置过，不确定 rex 读的是哪份 init.lua"
created: 2026-12-07
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24f0d-8a21-70a6-8dc1-78e111022374
last_verified: 2026-12-07
superseded_by: null
schema_version: 1
related: [rex-terminal-prefs-in-defaults-workspace-keys, rex-term-xterm-but-kitty-graphics]
---

# 怀疑 rex 被本地配置带偏时，先跑一条 init.lua 覆写探针

## 主张

「rex 的行为是不是被本地配置改了」这件事可以收敛成一个可判定的探针：`REX_CONFIG` / `XDG_CONFIG_HOME` 是否设置 + `~/.config/rex/init.lua` 是否存在 + 该文件里的 `bindings` / `removals` / `modes` / `actions` 计数。四个数都是 0 且文件不存在时，可以直接排除这条假设。

## 证据（2026-12-07 会话）

1. 探针命令（原样）：检查 `REX_CONFIG`、`XDG_CONFIG_HOME` 环境变量，打印 config 路径与 `exists`，再统计 init.lua 里的 bindings / removals / modes / actions。
2. 输出：

   ```
   Rex config overrides:  path: /Users/zodyne/.config/rex/init.lua exists: no
   bindings: 0 removals: 0 modes: 0 actions: 0
   ```

   → 本机没有 init.lua 覆写，rex 行为来自默认配置。

## 规则 / 边界

1. 排查 rex 异常行为（键位不对、模式不对）时把它当**第一步**，一条命令就能砍掉「本地覆写」这一整类原因。
2. 输出 `exists: no` + 计数全 0 时，结论只能是「无 init.lua 覆写」，继续查 TERM / 终端能力 / 上层包裹等其它原因。
3. 边界：切片只覆盖「文件不存在」这一支；`REX_CONFIG` / `XDG_CONFIG_HOME` 被设置、或 init.lua 存在时的读法未验证。注意 rex 的 GUI 外观/字体偏好不走这里（见 related 条目）。
