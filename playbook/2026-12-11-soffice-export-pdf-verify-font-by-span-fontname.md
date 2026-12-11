---
id: soffice-export-pdf-verify-font-by-span-fontname
type: lesson
status: validated
scope: global
domain: fontconfig
tags: [libreoffice, soffice, fontconfig, cjk, pdf, fitz, 字体校验]
triggers:
  - "用 soffice / LibreOffice 无头把 xlsx/pptx/docx 导成 PDF，要确认中文没有落到替身字体"
  - "fc-match 已经能匹配到目标中文 .otf，导出的 PDF 里中文却看着不对（失败信号）"
  - "从成品 PDF 逐段读出的 font 名是 LinuxLibertineG / Linux Biolinum 这类拉丁字体，而正文是中文"
  - "要证明『这份 PDF 用的是我指定的 CJK 字体』，准备只贴一张 fc-match 输出当证据（失败信号）"
  - "soffice 转换日志刷 Fontconfig warning，想判断自定义字体配置到底有没有被加载"
created: 2026-12-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a25f5b-c305-76eb-8499-3cec1eb17f08
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [fc-match-missing-font-silent-substitute-calibri-verdana, pptx-render-gate-soffice-pdf-text-extract, macos-soffice-not-on-path-use-app-bundle, validation-params-readable-from-artifact]
---

# soffice 导出的 PDF 用的是哪个字体，只能从 PDF 的 span font 字段读，fc-match 命中不算

## 主张

LibreOffice 无头导 PDF 时，"目标 CJK 字体有没有真的生效" 只能从**成品 PDF 自身**读（fitz 逐 span 取 font 名）；`fc-match` 能匹配到该字体的 `.otf` 文件**不构成生效证据**。本例 fontconfig 侧早已返回 `Noto Sans CJK SC`，导出的 PDF 里中文 span（`第 1 页`）的 font 名却是 `LinuxLibertineG`——即 fontconfig 解析成功、导出层没用上。修法是把一份自建 `fonts.conf` 经 `FONTCONFIG_FILE` 传给 soffice、并用 `SAL_FONTPATH` 指向自建 fontset 目录后重新导出，PDF 文本层回读才拿到正常中文。

## 证据（切片命令 ↔ 结果）

- 解析层先"通过"了：`$ fc-match 'Noto Sans CJK SC' --format='%{family}\n'; for c in soffice libreoffice pdftotext pdfinfo; do command -v "$c" …` → `Noto Sans CJK SC /Users/zodyne/.local/bin/soffice /opt/homebrew/bin/pdftotext /opt/homebrew/bin/pdfinfo`。
- 第一版导出照常完成、只留了一条警告：`$ … build.py && soffice '-env:UserInstallation=file:///Users/zodyne/Downloads/.adc-report.E6tKuo/…' …` → `/…/离线ADC注入验证_AI应用申报表.xlsx index rows: 29 breaks [12, 20] Fontconfig warning: no …`（转换成功，无报错）。
- 真正的判据来自 PDF 本体：`$ python3 -c "import fitz;from pathlib import Path;p=Path('…/formwork');doc=fitz.open(str(next(p.glob('*.pdf'))…` → `[(8.6899995803833, 'LinuxLibertineG', 'AFM761 · 离线 ADC 注入验证'), (8.6899995803833, 'LinuxLibertineG', '第 1 页'), (9.8979997…`——**中文 span 的 font 名是拉丁字体**。
- 顺着这条证据才去查实际命中文件与粗体变体：`$ fc-match 'Noto Sans CJK SC' --format='%{file}\n' …` → `/Users/zodyne/Library/Fonts/NotoSansCJKsc-Regular.otf`；`$ fc-match 'Noto Sans CJK SC:style=Bold' --format='%{file}\n' …` → `/Users/zodyne/Library/Fonts/NotoSansCJKsc-Bold.otf`（两处文件都在，问题不在"字体没装"）。
- 修法是给 soffice 传自建 fontconfig：`$ p='…/formwork'; FONTCONFIG_FILE="$p/fonts.conf" SAL_FONTPATH="$p/fontset" soffice "-env:UserInstallation=file…` → `convert …/离线ADC注入验证_AI应用申报表.xlsx as a Calc document -> …`；同时写文件清单里出现 `formwork/fonts.conf`（自建配置是本次新增的产物）。
- 修完用文本层回读确认中文排出来了：`$ pdftotext -layout "$p/离线ADC注入验证_AI应用申报表.pdf" "$p/printed.txt" …` → `[(1, 'AI 应用申报表', ['', '', 'AFM761 · 离线 ADC 注入验证 …`。

## 为什么

`fc-match` 与 soffice 之间隔着一整层字体解析链：fc-match 只回答"fontconfig 现在会把这个名字解析到哪个文件"，不含"该应用的转换进程加载了哪些字体目录、用了哪个配置"。而且导出失败是**静默**的——转换 rc、日志、页数、文件大小全都正常，唯一的异常是那条 `Fontconfig warning`（易被当成噪声）。把判据放在产物上（PDF span 的 font 名）才能把"我以为用的是 Noto"变成可复核事实；这也是 `validation-params-readable-from-artifact` 在本场景的一个具体落点。

## 边界 / 反例

- 切片**没有**对第一版（`LinuxLibertineG` 那版）做过 `pdftotext` 回读，因此不能断言"文本抽取看不出来"或"看得出来"；本条只主张"字体来源要看 font 字段"，不主张文本层一定失明。
- `LinuxLibertineG` 的具体成因（缺 CJK 字形后回退、还是自建 profile 下字体集没加载）切片未给根因；本条只记录"fc-match 命中 + 导出没用上"这一观测。
- 未做对照实验：单独 `FONTCONFIG_FILE` 是否就够、`SAL_FONTPATH` 是否必需，切片里两者是同时加的。要复用该修法时按单变量重测一次。
- 自建 fontset 需要把 Regular 与 Bold **各自**的真实文件放进去（本例两处 `fc-match --format='%{file}'` 返回的是两个不同文件），只放一个会让粗体退化。
- 字体名/文件路径是 2026-12-10 本机观测，换机器须重跑。

## 失败信号（未来命中即该想起本条）

- 交付验收里"字体正确"的证据只有一条 `fc-match` 输出，没有任何从 PDF 读回的 font 名。
- 中文 PDF 里段落 font 名是 `LinuxLibertine*` / `Liberation*` / `DejaVu*` 等拉丁字体。
- soffice 转换日志里 `Fontconfig warning: no <cachedir> elements found.` 被当成无关噪声跳过，而没顺手核一次导出字体。
