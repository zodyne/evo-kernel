---
id: ghostty-show-config-default-docs-query
type: playbook
status: validated
scope: global
domain: tooling
tags: [ghostty, config, cli, docs, version-gate, show-config]
triggers:
  - "要确认某个 Ghostty 配置项是否存在、默认值、从哪个版本引入"
  - "改 Ghostty 配置只能翻官网/猜选项名（失败信号：本地没有配置文档）"
  - "排查 Ghostty 透明/模糊/padding 行为，不确定配置项叫什么"
  - "升级 Ghostty 后想查新增了哪些配置开关"
created: 2026-09-24
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:62610bf5-8c58-4780-bd2a-576e9e1f5360
last_verified: 2026-09-24
superseded_by: null
schema_version: 1
---

# Ghostty 自带配置文档：`ghostty +show-config --default --docs`

**主张**：Ghostty 二进制自带全量配置文档。`ghostty +show-config --default --docs` 输出**所有默认配置项 + 每项说明 +
`# Available since: <版本>`**；据此可以回答「有没有这个选项、默认值多少、本机版本支不支持」，不必翻官网或靠猜。
本会话据此确认 `background-opacity-cells` 存在、自 1.2.0 起可用、默认 `false`。

## 证据（2026-09-24 本会话，命令 ↔ 结果）

- `ghostty +show-config --default --docs 2>/dev/null | grep -B2 -A12 '^background-opacity-cells'`
  → `#` / `# Available since: 1.2.0` / `background-opacity-cells = false` …（后续 `-A12` 还带出相邻项的注释）。

## 判据

1. 下结论前先跑 `ghostty +show-config --default --docs`，把「选项存在 + 引入版本 + 默认值」三件事一起确认；
   `Available since` 高于本机版本就说明写了也不生效。
2. 用 `grep -B2 -A12 '^<option>'` 看单项时，`-A` 会带出相邻选项的说明，容易张冠李戴；严格确认就把输出落盘后按空行分块读。

## 边界 / 反例

- 本会话还跑过 `ghostty +show-config`（不带 `--default`），但切片里没有留下它的独立输出，
  因此本条不主张「不带参数时显示的是什么」。
- 同机内置主题在 `/Applications/Ghostty.app/Contents/Resources/ghostty/themes/<ThemeName>`，与配置项文档是两回事，不要混用。
