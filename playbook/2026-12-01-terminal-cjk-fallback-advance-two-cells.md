---
id: terminal-cjk-fallback-advance-two-cells
type: lesson
status: validated
scope: global
domain: terminal-font
tags: [terminal, font, cjk, fonttools, fallback]
triggers:
  - "给等宽终端配中文回退字体，纠结选全宽 Sarasa 还是 S84/S88 窄变体"
  - "终端里中文比英文宽/窄、列错位或字被横向压扁（失败信号）"
  - "主字体是 Nerd Font / 纯拉丁等宽字体，中文缺字要配 fallback"
  - "想用名字猜某 CJK 字体在终端里是不是正好占两格"
created: 2026-12-01
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a2309b-07cd-760a-a354-1b6219b363ae
last_verified: 2026-12-01
superseded_by: null
schema_version: 1
related: [matplotlib-cjk-verify-font-before-plot]
---

配 CJK 回退字体前先用 fontTools 量 em 比例，别按字体名猜：主字体 cell = advance/upem，CJK 全角 advance 必须**恰好等于 2×cell**（即 1.0 em），否则中文与拉丁字符的列对不齐或字被压缩。

为什么：本次实测 Agave Nerd Font Mono（upem 2048，`M`/`0` advance 1024 = 0.5 em）的 cmap 里 `中`/`，`/`。`/`国` 全部 none——纯拉丁字体，中文必然落到 fallback；同一字号下 Sarasa Mono SC 是全角 1.0 em（upem 1000），15pt @2x 量得 cell=15.0px、2 格=30.0px、CJK advance=30.0px、**delta=0.0**，所以回退就该用全宽 `Sarasa Mono SC`，不需要名字带 S84/S88 的窄变体。

边界：只验证了 advance（水平格宽），不等于字重/行高/基线匹配；@1x 时同一关系成立（cell=7.5px、2 格=15px），但非整数 DPI 或非整数缩放下会出现亚像素误差。名字里的 S84/S88 是窄变体，别当"全宽 Sarasa"用；主字体 cmap 无 CJK 时先确认这点再调 fallback 配置，否则会白改配置。

证据：`fontTools` 脚本对 Agave 与 `~/Library/Fonts/Sarasa-SuperTTC.ttc` 取 face 后输出 `15pt @2x: cell=15.0px, 2 cells=30.0px, Sarasa CJK advance=30.0px, delta=0.0`；Agave cmap 检查输出 `中: none   ，: none   。: none   国: none`。
