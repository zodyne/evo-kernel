---
id: pptx-render-gate-soffice-pdf-text-extract
type: lesson
status: validated
scope: global
domain: pptx
tags: [pptx, soffice, pdf, fitz, 渲染校验, cjk]
triggers:
  - "脚本生成 pptx 后准备交付，想确认放映时字体/中文没丢，而不是只看文件大小和页数"
  - "生成脚本打印了 Written 就收工，没有一条命令去看过成品页面上到底排出了什么（失败信号）"
  - "改了字体或字号后要复跑生成，纠结怎么判断这轮比上轮好"
  - "怀疑 pptx 里中文变成方块/乱码/缺字，但 PowerPoint 不可用"
created: 2026-12-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a25f58-318f-76eb-8499-3cea9803fe98
last_verified: 2026-12-10
superseded_by: null
schema_version: 1
related: [pptx-text-overflow-measure-with-font-metrics, pptx-manual-edit-package-level-validation, macos-soffice-not-on-path-use-app-bundle, pil-cjk-annotation-font-pingfang-cannot-open]
---

# pptx 生成后同一脚本里 soffice 转 PDF + fitz 抽页文本回读，作为渲染级 gate

## 主张

生成 pptx 的脚本不要把「Written: ...pptx」当收尾：紧接着用 soffice 把成品转成 PDF，再用 fitz 打开 PDF 抽一页正文 `get_text()` 回读，用「能否读出干净的中文与数字」判断字体、编码、版式是否真的落地。本会话就是这么收口的——PDF 建在 `.adc-report.E6tKuo/qa/` 下，`d[23].get_text()` 回读出了完整可读的中文正文。

## 证据（切片命令 ↔ 结果）

- 生成 + 转换在同一命令链里：`$ work="$PWD/.adc-report.E6tKuo"; python3 "$work/talk_second.py" && profile="$(python3 -c '…')" …` → 输出 `Written: /Users/zodyne/Downloads/.adc-report.E6tKuo/离线ADC注入验证_主题汇报.pptx slides 34 source sections 31 warnings 0 convert …`。
- 同一条链下一轮以失败标记开头：`$ set -e; work="$PWD/.adc-report.E6tKuo"; python3 "$work/talk_second.py"; profile=…` → `✗ Written: /Users/zodyne/Downloads/.adc-report.E6tKuo/离线ADC注入验证_主题汇报.pptx slides 34 source sections 31 warnings 0 convert …`——说明该链带一个会打 `✗` 的门禁，而非无条件宣告成功。
- 渲染级回读确实做了，且读回的是正常中文：`$ python3 - <<'PY' import fitz … p=Path('.adc-report.E6tKuo/qa/离线ADC注入验证_主题汇报.pdf');d=fitz.open(p);print(d[23].get_text()); PY` → `四   /   案例 4 · 系统比例差 AFM761    /    研发方法分享 170 m 处差 0.18 m ，原因分落在两边 120 帧、逐个匹配相同检测单元。…`。
- 随后再跑一轮转为通过态（`Written: … warnings 0 convert …`），最后才清临时目录、只留成品：`离线ADC注入验证_主题汇报.pptx 469142`。
- 字体来源也经命令确认（不是靠猜）：`fc-match -f '%{family} | %{file}\n' 'Noto Sans CJK SC:style=Regular'` → `Noto Sans CJK SC | /Users/zodyne/Library/Fonts/NotoSansCJKsc-Regular.otf`。

## 为什么

pptx 结构完整、页数对、字节数正常，全都不证明页面上有字——缺字形会静默落到替代字体或变豆腐块，溢出的文字会在渲染时被裁掉。「PPTX → PDF → 抽文本」把交付物变成可 grep 的字符串，一条命令就能看出这页有没有中文、字有没有乱、段落有没有被吃掉；相比截图肉眼看，它还能进 diff、能在每轮重建后复跑。

## 边界 / 反例

- 抽 PDF 文本只能证明「字在、编码对、没被裁成空白」，证明不了版式好看、字号合适、图没压字；版式仍需渲染图或度量法（见 `pptx-text-overflow-measure-with-font-metrics`）。
- 若成品页里文字是图片化的（扫描件、转曲），`get_text()` 会返回空串，此时空串不是失败信号（参见 `scanned-pdf-empty-text-layer-render-pixmap`）。
- 切片只显示了 `✗` 门禁的输出行，未显示它所判定的具体条件与修复动作，「✗ 抓到了什么」属未证实部分；本条只主张「有 gate + 有 PDF 文本回读」这两个已证事实。
- 依赖本机有可用的 soffice；`command -v soffice` 为空时要走 app bundle 路径（见 `macos-soffice-not-on-path-use-app-bundle`）。
- 用自定义 fontconfig profile 调 soffice 时会刷 `Fontconfig warning: no <cachedir> elements found.`，切片显示该警告下转换照常完成——警告不等于渲染失败。

## 失败信号（未来命中即该想起本条）

- 生成脚本最后一行是 `Written: xxx.pptx`，之后没有任何针对成品的读回/渲染检查。
- 交付后才发现某页中文是方块、某段被文本框裁掉、讲者备注空白。
- 换字体/改字号后无法判断这轮是否真的生效，只能反复肉眼翻页。
