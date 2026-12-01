---
id: pptx-append-slide-by-xml-duplication
type: lesson
status: candidate
scope: global
domain: pptx
tags: [pptx, ooxml, slide, sldId, presentation-xml, 加页]
triggers:
  - "在既有 pptx 上追加一页成果页/附录页，想保留原主题与版式"
  - "新增了 ppt/slides/slideN.xml 但放映里看不到这一页（失败信号）"
  - "要把新页插到指定位置（第 3 页），不是追加到最后"
  - "改了 presentation.xml 的 <p:sldIdLst> 但页序/引用对不上"
  - "不想从零构造 slide，想继承现有页的 layout 和 rels"
created: 2026-10-15
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:a0a7b714-6ca2-4a03-9138-47e68ff09c08
last_verified: 2026-10-15
superseded_by: null
schema_version: 1
related: [pptx-manual-edit-package-level-validation]
---

# 给既有 pptx 追加一页：复制相邻页 XML + 在 presentation.xml 注册 sldId

## 主张

在既有 pptx 上追加一页，本次做法是**复制相邻页的 slide XML**（`ppt/slides/slide3.xml` ← `slide2.xml`），并在 `ppt/presentation.xml` 的 `<p:sldIdLst>` 里以**新 id + 新 rId** 注册到目标位置（本次 `id="258" r:id="rId13"`，插入 position 3）。复制既有页可以沿用那页的版式与关系引用，不必从零构造 slide。

## 证据（本会话命令 ↔ 结果）

- 解包后先看了包结构与关系：`un/ppt: _rels media notesMasters notesSlides presentation.xml presProps.xml slideLayouts slideMasters slides tableStyles`、`cat ppt/slides/_rels/slide1.xml.rels`、`cat ppt/notesSlides/_rels/notesSlide2.xml.rels` 均有输出。
- 加页动作的直接输出：`Created ppt/slides/slide3.xml from slide2.xml` + `Inserted <p:sldId id="258" r:id="rId13"/> into <p:sldIdLst> at position 3`。
- 之后用脚本反复改写 slide3 内容（输出 `slide3 written; …`），并拷回桌面：`~/Desktop/研发部2026年9月工作总结与10月规划PPT-信号处理_含点云过滤成果页.pptx`（17:55 → 22:04 多轮覆盖，原文件未动）。
- 收口走包级校验，多轮 `All validations PASSED!`（含 `removed parts: []`、`slide1/2 identical: True`，详见 related 条目）。

## 为什么

pptx 是一棵以 `presentation.xml` 为根、`sldIdLst` 为页序、逐页 `_rels` 指向 layout/media 的引用图。只把 `slideN.xml` 放进 zip 而不注册 `sldId`/`rId`，放映端不会显示这一页；从零写一个 slide XML 又容易漏掉 layout 引用、版式继承与关系文件，复制相邻页则天然带着这些引用。

## 边界 / 反例

- 切片只证明「复制 + 注册 + 后续校验通过」这条成功链；未展示「只加 slide XML 不注册 sldId」的失败对照，上述机制按 OOXML 结构解释。
- 新页若引用了新增 media，还要处理页级 rels 与图片槽位（见 `pptx-media-slot-verify-by-sha256`）；本节只覆盖页面注册这一步。
- 若复制页带 notesSlides，需要同步处理对应 notes 关系（本会话查看过 `notesSlide2.xml.rels`，但切片未展示其后续处置）。
- 改的是原文件的**副本**：本次始终 `cp out.pptx ~/Desktop/...`，原 PPT 保留不动。

## 失败信号（未来命中即该想起本条）

- 新页 XML 已放进 `ppt/slides/`，但放映/渲染里页数没变或该页显示为空。
- `presentation.xml` 的 `sldIdLst` 里找不到新页的 `sldId`（或 id/rId 与 `_rels` 对不上）。
- pptx 能打开但提示需要修复，页序与预期位置不一致。
