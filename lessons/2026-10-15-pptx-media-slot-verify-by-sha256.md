---
id: pptx-media-slot-verify-by-sha256
type: lesson
status: candidate
scope: global
domain: pptx
tags: [pptx, ooxml, media, sha256, zipfile, hash]
triggers:
  - "替换/新增 pptx 里的图片后，要确认新图真的进了那个 media 槽位"
  - "media/imageN.* 名字与内容对不上，多轮替换后分不清哪张是哪张（失败信号）"
  - "同一张图在多个版本间反复换，靠文件名/尺寸判断不可靠"
  - "zip 级重打包后想按字节确认嵌入图就是源图"
  - "改图后要证明除这张图外没动别的部件"
created: 2026-10-15
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:a0a7b714-6ca2-4a03-9138-47e68ff09c08
last_verified: 2026-10-15
superseded_by: null
schema_version: 1
related: [pptx-manual-edit-package-level-validation]
---

# pptx 换图后按 sha256 核对 media 槽位，别按文件名想当然

## 主张

在 pptx 里替换/新增图片后，不要用 `ppt/media/imageN.*` 的文件名或图片尺寸推断「新图已经就位」；解包 zip 读取该 media 部件的字节，与目标源图做 sha256 比对。本会话每轮都跑：`image10 == abstract schematic: True`，随后换图再跑 `image10 == flow`——用字节相等确认 `image10` 槽位里装的正是本轮要嵌的那张图。

## 证据（本会话命令 ↔ 结果）

- 校验脚本（会话命令片段 `python3 -I - <<'EOF'` + `import zipfile,hashlib`）输出：
  - `image10 == abstract schematic: True`，紧随其后是成品 `…_含点云过滤成果页.pptx`（1 292 823 B，20:07）。
  - 下一轮换图后：`All validations PASSED! slide1/2 identical: True image10 == flow`。
- 最后一轮包校验输出仍列出该槽位：`media: ['ppt/media/image1.jpeg', 'ppt/media/image10.png', 'ppt/media/im…']`。

## 为什么

pptx 的 media 文件名只是包内编号（`image10.png` 这类），复制页/重打包时槽位会被复用、替换、重排；同一张图也可能以不同压缩/格式出现。文件名和尺寸都只是弱标识，唯一可判定的是字节：hash 相同即同一份位图数据进了该槽位。

## 边界 / 反例

- 切片展示了比对结果为 True 的输出与脚本用了 `zipfile+hashlib`，未完整展示源图路径与比对键名（`abstract schematic` / `flow` 是输出里的标签）。
- hash 相同只证明字节一致，不证明这张图在版面上位置/尺寸正确——版式要用渲染图或 XML 坐标另行确认。
- 与「跨文档判断两张图是否同一张」（`embedded-image-sha256-cross-doc-same-figure`）是不同问题：本节问的是「新图有没有真进目标槽位」。

## 失败信号（未来命中即该想起本条）

- 换图后放映里还是旧图/错图，而包校验却「通过」。
- 多轮替换后 `imageN` 编号变了，无法从文件名判断哪张是哪张。
- 新图进 zip 后大小对了但内容其实是上一版（槽位被复用时最容易发生）。
