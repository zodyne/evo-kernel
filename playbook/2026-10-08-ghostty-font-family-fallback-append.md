---
id: ghostty-font-family-fallback-append
type: playbook
status: validated
scope: global
domain: ghostty
tags: [ghostty, font-family, font, fallback, cjk]
triggers:
  - "Ghostty 里配主字体 + CJK 回退字体（写多个 font-family）"
  - "font-family 写了两行，不确定第二行是覆盖第一行还是当回退"
  - "想只保留一个 font-family，删掉旧行后回退链仍在（失败信号）"
  - "排查 Ghostty 中文字体缺字时落到了哪个回退字体"
created: 2026-10-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:34eb15fe-38d2-41b6-8fad-66165f27f6f8
last_verified: 2026-10-08
superseded_by: null
schema_version: 1
related: [ghostty-show-config-default-docs-query, ghostty-list-fonts-family-name-check]
---

# Ghostty 多个 font-family 是追加成回退链，覆盖要用空串

**主张**：Ghostty 配置里每多写一行 `font-family = <family>`，都是往字体回退链上**追加**一项，而不是覆盖前一项；要把已设置的值覆盖掉，写 `font-family = ""`（空字符串）。依据是 Ghostty 二进制自带的配置文档原文（`+show-config --default --docs`）。

**判据 / 为什么**：
1. 用 `ghostty +show-config | rg '^font-'` 看当前实际生效的链——本机生效值里同时出现两行 `font-family`（`Agave Nerd Font Mono`、`LXGW WenKai Mono`），另有独立的 `font-family-bold`。
2. `ghostty +show-config --default --docs` 在对应项下写明：
   `# If you want to overwrite a previous set value rather than append a fallback, # specify the value as "" (empty string)`
3. 配置族名前可先用 `ghostty +list-fonts` 核对 Ghostty 认到的族名。

**边界 / 反例**：
- 切片只覆盖 `font-family` 一项的语义；`font-family-bold` 等派生项在 `+show-config` 里单独成行，不要假定所有 `font-*` 项共用同一条链。
- `""` 覆盖写法来自本地文档原文，本会话**没有实际执行**过 `font-family = ""`（切片里没有该配置及其生效输出），属文档依据而非行为实测。

**证据（本会话命令 ↔ 结果）**：
- `ghostty +show-config 2>&1 | rg '^font-(family|size|thicken)'` → 生效值含两条 `font-family`（`Agave Nerd Font Mono`、`LXGW WenKai Mono`）及 `font-family-bold = Agave Nerd Font Mono`
- `ghostty +show-config --default --docs 2>/dev/null | sed -n '56,90p'` → 上述追加/覆盖语义原文
- `ghostty +list-fonts 2>/dev/null | rg -i -A3 '^Agave'` → 列出 `Agave Nerd Font Mono` 等族名
- 收尾自检：`ghostty +validate-config >/dev/null 2>&1; echo "validate rc=$?"` → `validate rc=0`；`ghostty +show-config` → `font-size = 15`（本次改的是字号，未动字体族）
