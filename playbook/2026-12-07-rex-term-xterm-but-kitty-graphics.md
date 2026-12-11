---
id: rex-term-xterm-but-kitty-graphics
type: lesson
status: validated
scope: global
domain: terminal
tags: [rex, kitty-graphics-protocol, term, nvim, image, terminal-detection]
triggers:
  - "在 Rex 终端里 nvim 图片 / mermaid 不显示，怀疑终端没有图形能力"
  - "看到 TERM=xterm-256color 就判定不支持 Kitty graphics（失败信号）"
  - "要探测终端是否支持 Kitty graphics / sixel，手上只有 TERM / TERM_PROGRAM"
  - "snacks.image / image.nvim 在 Rex 里只显示占位符或不渲染"
  - "给终端图形能力写门控，需要一条可复现的协议 query 回复"
created: 2026-12-07
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24e4d-c813-70a6-8dc1-78def54d9ac4
last_verified: 2026-12-07
superseded_by: null
schema_version: 1
related: [rex-init-lua-override-preflight]
---

# Rex 的 TERM 是 xterm-256color，但它支持 Kitty 图形协议

## 主张

在 Rex 终端里判断「能不能显示图片」时，不能看 `TERM` / `TERM_PROGRAM`：Rex 报 `TERM=xterm-256color`、`TERM_PROGRAM=rex`，但对 Kitty graphics query 回 `\x1b_Gi=31;OK`，也能直接接收 PNG 并放置（`send_png_file` 回 `\x1b_Gi=4187;OK`）。任何 `TERM =~ kitty|wezterm|ghostty` 的图形能力门控，都会在 Rex 里把「支持图形」误判成「不支持」。

## 证据（2026-12-07 会话）

```
cwd=... TERM=xterm-256color TERM_PROGRAM=rex
```

向 Rex 发 Kitty graphics query 后的原始回复：

```
{ "TERM_PROGRAM": "rex", "TERM": "xterm-256color",
  "reply": "b'\\x1bP>|rex 0.1.0-preview.25\\x1b\\\\\\x1b_Gi=31;OK" }
```

PNG 传输/放置探针：

```
--- Rex PNG transfer and placement ---
{ "send_png_file": "b'\\x1b_Gi=4187;OK\\x1b\\..."
```

`\x1b_Gi=31;OK` / `\x1b_Gi=4187;OK` 是 Kitty graphics 协议的肯定应答；DA1 回复里终端自报 `rex 0.1.0-preview.25`。

## 为什么

Rex 用 xterm 的 TERM 名对外宣告，图形能力靠协议动态协商而非 TERM 名宣告。只看 TERM 会漏掉「支持图形但不自称 kitty」的终端，进而让 nvim 图片类插件的检测逻辑直接关掉图像。

## 规则 / 边界

1. 探测而非猜：发 Kitty graphics query，读到 `\x1b_Gi=<id>;OK` 才算支持，再用 DA1 回复确认终端身份。
2. 同样的门控问题适用于 sixel/Kitty 能力探测，不要用 TERM 白名单。
3. 结论来自 Rex `0.1.0-preview.25` 实测；终端升级后应重新探测，不要固化成「Rex 永远支持」。
