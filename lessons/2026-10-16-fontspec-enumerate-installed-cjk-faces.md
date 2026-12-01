---
id: fontspec-enumerate-installed-cjk-faces
type: lesson
status: candidate
scope: global
domain: latex
tags: [xelatex, fontspec, cjk, font, macos, songti]
triggers:
  - 'xelatex+fontspec 报 ! Package fontspec Error（字体/字重找不到）'
  - '给中文文档设 \setCJKmainfont，不确定本机装了哪些 face 与字重'
  - '想指定 CJK 字体的 Bold/Black 等样式，凭家族名猜样式名写错'
  - 'macOS 上枚举某个 CJK 字体系列实际可用的样式，再决定字体设置'
created: 2026-10-16
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:4430c1be-bb9b-4952-aad9-3141408620e1
last_verified: 2026-10-16
superseded_by: null
schema_version: 1
related: [xelatex-latin-modern-missing-cjk-symbol-glyphs]
---

# fontspec 报字体错误：先枚举本机实际可用的 CJK face 再写字体设置

## 主张

macOS 上 xelatex+fontspec 报 `! Package fontspec Error`（字体或字重找不到）时，不要凭家族名猜样式——先枚举该系列实际安装的 face（本会话输出显示 Songti SC 有 style=Black / style=Bold / style=Light 等独立样式），再按实际面名写字体设置。

## 证据（本会话切片，命令 ↔ 结果）

- 主文档首跑硬错误集中在 fontspec：`pass1 rc=1 pass2 rc=1 --- hard errors --- 278:! Package fontspec Error: 291:! Package fontspec Error: 304:! Package fo`。
- 随后枚举本机 CJK 字体的可用 face，命令标题 `=== available CJK faces with bold ===`，逐个 family 列出样式 ↳ `--- Songti SC ---   style=Black,黑體,黑体   style=Bold,粗體,粗体   style=Light,細體,细体 ...`。
- 枚举后（同批还补了 url 宏包）复编：`pass1 rc=0 pass2 rc=0 --- hard errors --- --- missing chars: 1`——fontspec 硬错误清零，此后各轮均为 `errors: 0`。

## 边界

- 枚举输出里的 `style=...` 是字体实际样式/face 名；家族名存在不代表某个字重或样式可用。
- 本条的判据是 fontspec 硬错误清零，与 `Missing character`（字形缺失、PDF 里符号消失）是两类问题，后者见 [[xelatex-latin-modern-missing-cjk-symbol-glyphs]]。
- 切片未保留字体设置的具体 diff；因果链按命令顺序呈现（fontspec 报错 → 枚举实际 face → 复编无 fontspec 错误）。
