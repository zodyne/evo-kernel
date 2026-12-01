---
id: pptx-manual-edit-package-level-validation
type: lesson
status: candidate
scope: global
domain: pptx
tags: [pptx, ooxml, validation, zip, rels, 回归校验]
triggers:
  - "用脚本解包/重打包 pptx（加页、换图、改 XML）后准备交付"
  - "PowerPoint/python-pptx 能打开就算过了吗（失败信号：打开正常不代表包结构没坏）"
  - "要确认多轮编辑只动了预期部件，没有误删/误增"
  - "每轮改完 pptx 想跑一个不依赖肉眼的回归校验"
  - "替换 pptx 里的图片/文字后，想知道除预期外还有哪些部件变了"
created: 2026-10-15
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:a0a7b714-6ca2-4a03-9138-47e68ff09c08
last_verified: 2026-10-15
superseded_by: null
schema_version: 1
related: [pptx-append-slide-by-xml-duplication, pptx-media-slot-verify-by-sha256]
---

# 手工编辑 pptx 后要以「部件集合 diff + 未动页字节一致」收口，不能只看能不能打开

## 主张

对 pptx 做了 zip 级手工编辑（加页、换 media、改 XML）后，收口校验要看三件事：① **removed parts 为空**——没有被误删的部件；② **added parts 与本次预期新增一致**——多出来的部件要能逐一对上（本次是多张 `ppt/media/image*.png/jpeg` 与 `ppt/notesSlides/_rels/...`）；③ **未编辑的页字节保持 identical**（本次多轮输出 `slide1/2 identical: True`）。包级校验通过后，才把文件拷去交付位置。

## 证据（本会话命令 ↔ 结果）

- 加页 + 换图后反复出现的校验输出：
  - `All validations PASSED! removed parts: [] added parts: ['ppt/media/image10.png', 'ppt/media/image11.png', 'ppt/media/ima…']`
  - `All validations PASSED! removed: [] added: ['ppt/media/image10.png', 'ppt/media/image9.jpeg', 'ppt/notesSlides/_rels/not…']`
  - `All validations PASSED! slide1/2 identical: True …`（多轮）
  - 最后一轮：`All validations PASSED! slide1/2 identical: True media: ['ppt/media/image1.jpeg', 'ppt/media/image10.png', 'ppt/media/im…']`
- 校验通过后才 `cp out.pptx ~/Desktop/研发部2026年9月工作总结与10月规划PPT-信号处理_含点云过滤成果页.pptx`（17:55 / 19:46 / 20:05 / 20:16 / 22:04 多轮产物）。

## 为什么

OOXML 是 zip + `[Content_Types].xml` + 关系图的组合，手工重打包最容易出的问题是「部件在、关系不在」「部件被覆盖删除」「content-type 缺登记」。这些问题不必然导致 python-pptx 或预览打开时立刻报错，但会在交付端（PowerPoint 修复提示、放映缺图）暴露。把「部件增删清单」显式打出来并核对，是成本最低的兜底。

## 边界 / 反例

- 校验脚本来自本机 pptx skill（会话里以 `SK=~/.claude/skills/synced/.../pptx` 执行），切片只展示了它的输出格式，未展示实现；removed/added 的判定按输出文字理解。
- 「未动页 identical」是对未编辑 slide 部件做字节比较（本次为 slide1/2），它保证编辑没有顺手动到别的页，但不保证新页的版式在视觉上没问题——视觉仍要看渲染图（本次每轮另出 `qa-*.jpg`）。
- 校验全绿不等于内容正确：图换错槽位、文字贴错框都可能包结构完好（图槽位另见 `pptx-media-slot-verify-by-sha256`）。

## 失败信号（未来命中即该想起本条）

- 校验输出里 `removed parts` 非空（即使 PowerPoint 还能打开）。
- `added parts` 出现预期之外的部件，或预期新增的图不在列表里。
- 未编辑的 slide 被报 changed/非 identical。
- 交付端 PowerPoint 提示「需要修复」或放映时缺页/缺图。
