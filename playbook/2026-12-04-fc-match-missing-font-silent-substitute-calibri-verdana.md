---
id: fc-match-missing-font-silent-substitute-calibri-verdana
type: lesson
status: validated
scope: global
domain: fontconfig
tags: [fontconfig, fc-match, calibri, verdana, carlito, pptx, 字体替换]
triggers:
  - "用 fc-match 确认某个字体在不在，结果拿到一个路径就当成装好了"
  - "fc-match Calibri 返回 Verdana.ttf，想不通为什么没有报错"
  - "在没装 Office 的 macOS 上按 Calibri 度量算 pptx 文本框会不会溢出"
  - "需要 Calibri 的等度量替代字体（Carlito）来复现 Word/PowerPoint 排版"
  - "字体名解析链路（fontconfig → 实际 ttf）给出的字体族和你以为的不一致"
created: 2026-12-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a239ca-ce74-75ce-8eef-5d181559f30f
last_verified: 2026-12-04
superseded_by: null
schema_version: 1
related: [macos-font-visibility-without-pyobjc, pptx-text-overflow-measure-with-font-metrics]
---

# fc-match 对缺失字体不报错：本机 fc-match Calibri 给的是 Verdana.ttf

## 主张

`fc-match` 是「就近匹配」而不是「存在性检查」：本机没装 Calibri（`/Applications` 里只有 Keynote/Numbers/Pages，没有 Office），`fc-match Calibri -f '%{file}\n'` 不报错，直接返回 `/System/Library/Fonts/Supplemental/Verdana.ttf`。所以任何「按 fontconfig 解析字体名再算字宽/行高」的排版判断，在没有 Calibri 的机器上算的是 Verdana 的度量，结论不能代表原稿。

## 证据（切片命令 ↔ 结果）

- `$ set -eu; fc-match Calibri -f '%{file}\n'; fc-match Georgia -f '%{file}\n'; for suffix in Regular Bold Italic BoldItalic; do curl …` → `/System/Library/Fonts/Supplemental/Verdana.ttf` / `/System/Library/Fonts/Supplemental/Georgia.ttf` / `curl: (28) Operation timed out`。
- 同会话前面的机器盘点说明本机确实没有 Calibri 来源：`ls -1 /Applications; ls -1 "$HOME/Applications" …` → `Battery.app Cataclysm.app Docker.app draw.io.app Ghostty.app Hex Fiend.app IINA.app Keynote.app Numbers.app Pages.app QQ…`（无 Microsoft Office）；另一条探测输出里 `{'PIL': True, 'lxml': True, 'pptx': False, 'fitz': True}` 也说明没走 Office 栈。
- 想要等度量替代（Carlito）时也卡住了：`for suffix in Regular Bold; do curl -fsS --connect-timeout 3 --max-time 20 "https://raw.githubusercontent.com/google/fonts/main/ofl/carlito/Ca…` → `curl: (28) Operation timed out`（第三方 CDN 方案见 `raw-github-download-timeout-use-jsdelivr-cdn`）。

## 为什么

fontconfig 的职责就是「任何名字都给你一个字体」，返回值里不含「这是替代品」的标记；调用方只看到一条合法路径，就默认度量可信。而 Verdana 与 Calibri 是不同字面宽度的字体，替换后字宽/行高都会变，于是「这段文字超框 15pt」这类数字会系统性偏移——要么虚报溢出、要么漏报。

## 边界 / 反例

- `fc-match` 的替代结果取决于本机装了什么：换台机器可能返回 DejaVu、Liberation 等，不能照抄「Calibri→Verdana」这个映射。
- 本次没有验证装上 Carlito 之后度量是否与真 Calibri 一致（下载就超时了）；只证明了「缺失时静默替代」这一件事。
- 若目的只是渲染个大概样子、不度量，替代字体可以接受；本条针对的是**用度量下结论**的场景。

## 失败信号

- `fc-match <字体名>` 返回的路径文件名和请求的字体名对不上（Calibri → Verdana）。
- 排版溢出/换行测算结果与肉眼看到的差别很大。
- `fc-list | grep -i <字体名>` 为空，但 `fc-match` 照样给出路径。
