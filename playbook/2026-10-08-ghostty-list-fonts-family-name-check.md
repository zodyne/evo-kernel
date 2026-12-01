---
id: ghostty-list-fonts-family-name-check
type: playbook
status: validated
scope: global
domain: ghostty
tags: [ghostty, list-fonts, fc-list, font-family]
triggers:
  - "Ghostty 里写了 font-family 但字体没换（失败信号：仍回退到默认/别的字体）"
  - "不确定某个已安装字体在 Ghostty 里的族名怎么写"
  - "要确认 Nerd Font 变体（Mono / Bold / Regular）在 Ghostty 里各自叫什么"
  - "fc-list 有输出，但不知道 Ghostty 认不认这个字体"
created: 2026-10-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:34eb15fe-38d2-41b6-8fad-66165f27f6f8
last_verified: 2026-10-08
superseded_by: null
schema_version: 1
related: [ghostty-font-family-fallback-append, ghostty-show-config-default-docs-query]
---

# 用 `ghostty +list-fonts` 核对配置里要写的字体族名

**主张**：`ghostty +list-fonts` 直接输出 Ghostty 实际可见的字体族名清单（含 Nerd Font 各变体），`font-family` 里要写的就是这份清单里的族名。本会话据此确认 `Agave Nerd Font Mono` 可用，且与 `fc-list` 显示的族名一致。

**判据 / 为什么**：
1. 改 `font-family` 前先跑 `ghostty +list-fonts | rg -i <字体关键词>`，拿到 Ghostty 认到的族名，不用猜字体文件名的写法。
2. 可再与 `fc-list`（或 `ls ~/Library/Fonts`）对照，确认字体确实装在本机；本次两边一致：`~/Library/Fonts/AgaveNerdFontMono-Regular.ttf: Agave Nerd Font Mono:style=Regular`。

**边界 / 反例**：
- 本会话 `fc-list` 与 `ghostty +list-fonts` 的族名一致，没有出现「两处名称不一致」的实例；不要据此声称 fc-list 不可靠。
- `+list-fonts` 只证明字体对 Ghostty 可见，不证明写了 `font-family` 就生效——生效与否要用 `ghostty +show-config | rg '^font-'` 看实际值。

**证据（本会话命令 ↔ 结果）**：
- `ghostty +list-fonts 2>/dev/null | rg -i -A3 '^Agave'` → `Agave Nerd Font` / `Agave Nerd Font Bold` / `Agave Nerd Font Regular` / `Agave Nerd Font Mono` / `Agave Nerd Font Mono Bold` …
- `fc-list 2>/dev/null | rg -i agave` → `/Users/zodyne/Library/Fonts/AgaveNerdFontMono-Regular.ttf: Agave Nerd Font Mono:style=Regular`
- `ghostty +show-config 2>&1 | rg '^font-(family|size|thicken)'` → `font-family = Agave Nerd Font Mono`（配置里用的正是清单中的族名）
- `ghostty +version` → `Ghostty 1.3`（`+list-fonts` 在该版本可用）
