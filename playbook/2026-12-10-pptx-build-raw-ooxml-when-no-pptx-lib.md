---
id: pptx-build-raw-ooxml-when-no-pptx-lib
type: lesson
status: validated
scope: global
domain: pptx
tags: [pptx, ooxml, zipfile, lxml, 工具链探测, 生成]
triggers:
  - "要在本机用脚本从零生成 pptx（汇报稿/长文档转 deck），第一反应是 pip install python-pptx 或 npm i pptxgenjs"
  - "python3 -c 'find_spec(\"pptx\")' 返回 None / node 报 xxx not local（失败信号）"
  - "probe 完发现只有 openpyxl / PIL / bs4 / lxml / fitz，没有任何幻灯片库，纠结要不要先装依赖"
  - "生成 30 页以上、要逐页讲者备注的 deck，担心手写 XML 写不动"
created: 2026-12-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a25f58-318f-76eb-8499-3cea9803fe98
last_verified: 2026-12-10
superseded_by: null
schema_version: 1
related: [pptx-manual-edit-package-level-validation, pptx-text-overflow-measure-with-font-metrics]
---

# 没有 python-pptx / pptxgenjs 就不装库：先 probe，再用 zipfile+lxml 直接拼 OOXML

## 主张

生成 pptx 前先探一遍本机到底有什么（Python 用 `importlib.util.find_spec`，Node 用 `require.resolve`），探到没有幻灯片库就直接写 OOXML（`zipfile` 打包 + `lxml` 生成 slide / notesSlide / rels），不要为这一步去装依赖。本会话 probe 结果是 python 侧 `pptx False`、`reportlab False`、`cairosvg False`（`openpyxl / PIL / bs4 / lxml / fitz / fontTools` 为 True），node 侧 `pptxgenjs not local / sharp not local / canvas not local`；在这个前提下仍产出了 34 页、每页带讲者备注的 pptx（`离线ADC注入验证_主题汇报.pptx` 469142 字节）。

## 证据（切片命令 ↔ 结果）

- `$ python3 - <<'PY' from importlib.util import find_spec for mod in ['pptx','openpyxl','PIL','bs4','lxml','fitz','reportlab','cairosvg','fontTools']: pr…` → `pptx False openpyxl True PIL True bs4 True lxml True fitz True reportlab False cairosvg False fontTools True`。
- `$ node -e 'for (const m of ["pptxgenjs","sharp","canvas"]) {try {console.log(m, require.resolve(m))} catch {console.log(m,"not local")}}'; npm root -g; …` → `pptxgenjs not local sharp not local canvas not local /opt/homebrew/lib/node_modules …`。
- 生成侧确实是自建包结构而非调库：本会话写出的脚本为 `deck_engine.py` / `talk_first.py` / `talk_second.py` / `check_render.py`，跑 `python3 '.adc-report.E6tKuo/talk_second.py'` 输出 `Written: /Users/zodyne/Downloads/.adc-report.E6tKuo/离线ADC注入验证_主题汇报.pptx slides 34 source sections 31 warnings 0`。
- 自建 OOXML 的关系图被自己的校验脚本确认完整：`All OPC relationships resolved; 34 slide titles and 34 populated speaker notes; size 438950`。
- 成品落盘：`离线ADC注入验证_主题汇报.pptx 469142`（临时目录清掉后只留成品）。

## 为什么

装库在本机是纯开销：python-pptx 装上了也绕不开「讲者备注、sldLayout 复用、theme 字体」这些要靠 XML 直接写的地方，而 `zipfile + lxml` 本来就在标准依赖里（lxml 已装）。先 probe 再决定，避免把一次生成任务变成一次环境搭建任务；反过来，探明 openpyxl / PIL / fitz / fontTools 在，也直接定下了「xlsx 用 openpyxl、渲染核对用 fitz」的分工，省掉试错。

## 边界 / 反例

- 本条不主张「手写 OOXML 永远比用库好」。若本次任务只是改既有 pptx 里几个字，或环境里 python-pptx 已装好且只要简单版式，用库更省事。
- 手写包结构的代价是必须自己负责 `[Content_Types].xml` 与 rels 完整性，收口要跑包级校验（见 `pptx-manual-edit-package-level-validation`）；本条只覆盖「生成」，不覆盖「校验」。
- 切片未展示 `deck_engine.py` 内部实现，「自建 OOXML」是由「无任何幻灯片库 + 产出成品 + 自身输出 OPC 关系已解析」三点推得的，未见源码。
- 探到的库清单是本机（macOS / homebrew node 全局目录 `/opt/homebrew/lib/node_modules`）快照，换机器要重探，不能照抄。

## 失败信号（未来命中即该想起本条）

- 任务一开始就 `pip install python-pptx` 或 `npm i pptxgenjs`，装完发现版式/备注还得改 XML。
- 生成的 pptx 里备注页空白、或放映时提示「需要修复」（多半是少了 notesSlide 的 rels / content-type）。
- 明明本机已有 lxml+zipfile 却在找「幻灯片生成工具」。
