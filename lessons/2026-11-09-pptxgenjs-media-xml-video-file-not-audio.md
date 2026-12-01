---
id: pptxgenjs-media-xml-video-file-not-audio
type: lesson
status: candidate
scope: global
domain: pptx
tags: [pptx, pptxgenjs, ooxml, audio, media, rels]
triggers:
  - "用 pptxgenjs 给幻灯片嵌 mp3 背景音乐，补丁报 audio relationship not found"
  - "在 pptxgenjs 的 slide XML 里找 a:audioFile 却只看到 a:videoFile"
  - "后处理 pptx 的 media/audio 关系，不确定库生成了哪条 rel"
  - "pptx 里音乐不播放，检查 slideN.xml.rels 的媒体关系"
  - "要给 addMedia 生成的媒体补音频专用关系"
created: 2026-11-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:38469fcc-de64-4d05-a110-c15fb04ca928
last_verified: 2026-11-07
superseded_by: null
schema_version: 1
---

# pptxgenjs 的媒体 XML 写的是 a:videoFile：别假设已有 audio 关系

## 主张

pptxgenjs 的 slide 媒体 XML 走的是 `<a:videoFile r:link="rId…"/>`（本会话在 `pptxgen.cjs` 5605 行附近直接读到），不是 `a:audioFile`；按「音频专用关系」去后处理会失败——本会话的补丁检查 `if (!relRe.test(rels))` 直接抛 `audio relationship not found`。给 mp3 做 BGM 时先解包看 `slideN.xml` 和 `slideN.xml.rels` 实际写了哪条媒体关系，再决定补什么，不要按 `a:audioFile` 的假设写死。

## 证据（命令 ↔ 结果）

- 库源码：`sed -n 5605,5640p node_modules/pptxgenjs/dist/pptxgen.cjs…` → `strSlideXml += '  <a:videoFile r:link="rId${slideItemObj.mediaRid}"/>'; …`。
- 后处理失败：`cp build_v3.js build_v4.js && cat > patch_v4.py …` → `patched v4  if (!relRe.test(rels)) throw new Error("audio relationship not found"); Error: audio relationship not found`。
- 修完后构建通过：`NODE_PATH=$PWD/node_modules node build_v4.js` → `wrote .../I_Can_Help_v4.pptx All valid`。
- 最终 slide XML 里是带 media action 的图片节点：`<p:pic><p:nvPicPr><p:cNvPr id="8" name="bgm"><a:hlinkClick r:id="" action="ppaction://media"/></p:cNvPr> …`。

## 为什么

至少在本会话的媒体路径里，pptxgenjs 生成的 slide XML 是 `p:pic` + `a:videoFile`，而不是音频专用的 `a:audioFile`。后处理脚本如果按关系类型 `audio` 去找 rels，就会找不到；实际关系名/类型要看生成的 `slideN.xml.rels`，再决定是复用还是新增。

## 边界 / 反例

- 切片只展示了「按 audio 关系假设会报错」和「最终 XML 是带 `ppaction://media` 的 `p:pic`」，**没有展示 patch_v4.py 的完整修法**；不要把它当成可直接复制的补丁。
- 机器上没有 PowerPoint，最终只做了包结构检查，未能实际播放/试听循环。
- 本条不否定「给 mp3 补 `a:audioFile`」的做法；它只说明不能假设 pptxgenjs 已经生成了那条关系。
