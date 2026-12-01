---
id: pptxgenjs-empty-shape-name-blocks-animation
type: lesson
status: candidate
scope: global
domain: pptx
tags: [pptx, pptxgenjs, ooxml, animation, cnvpr]
triggers:
  - "用 pptxgenjs 生成 pptx 后再注入 p:timing 动画，构建报 no shape named ..."
  - "解包 slide XML 发现 p:cNvPr 的 name 为空，按名字找不到形状"
  - "要把动画目标从形状名解析成 spTgt/spid"
  - "pptxgenjs 生成的标题占位符没有 name，动画只对部分页生效"
  - "手工给 pptx 加动画后 PowerPoint 报修复或动画不出现"
created: 2026-11-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:38469fcc-de64-4d05-a110-c15fb04ca928
last_verified: 2026-11-07
superseded_by: null
schema_version: 1
---

# pptxgenjs 的 title 占位符 name 可能为空：按名字注入动画会报 no shape named

## 主张

用 pptxgenjs 生成 slide 后再注入 `p:timing` 动画、并按形状名解析 `spTgt/spid` 时，不能假设形状已经有名字：本会话 title 占位符的 XML 是 `<p:cNvPr id="1" name="" ...>`，`timingXml` 直接抛 `no shape named s3_title`。要先把 slide XML 里 `<p:ph type="title">` 的占位符匹配出来并写入一个确定的 name，再做名字→id 解析，构建才通过。

## 证据（命令 ↔ 结果）

- 构建报错：`node build.js ...` → `at timingXml (.../anim.js:59:11)`。
- 定位：`node build.js 2>&1 | grep -m2 Error; rm -rf x && mkdir x && unzip -q ../I_Can_Help.pptx` → `if (!spid) throw new Error("no shape named " + name); Error: no shape named s3_title <p:cNvPr id="1" name="" ...`。
- 修法：把 `sp.includes('<p:ph type="title"')` 换成 `/<p:ph\s[^>]*type="title"/.test(sp) ? sp.replace(/(<p:cNvPr id="\d+" name=")[^"]*"/, '$1Title"') : sp);`，给 title 占位符补 name；随后 `node build.js` → `1 wrote .../I_Can_Help.pptx`、`All vali…`。

## 为什么

pptxgenjs 负责生成 slide 的形状树，`p:cNvPr@name` 不是稳定可用的标识——本会话的 title 占位符就是空串。自定义动画注入若拿「可读名字」当中间键，查找不到就抛错；真正的动画目标需要 `spid`，名字只是解析入口。先在 XML 层把 name 补齐，等于给解析器一个确定的键。

## 边界 / 反例

- 本会话只验证了 title 占位符；`addText` / `addShape` 生成的其他形状是否也空 name，未逐一验证。
- 若动画注入直接按 `p:cNvPr@id`（spid）写 `<p:spTgt spid="..."/>`，不需要名字，也就不需要这条补丁。
- 匹配 `<p:ph type="title">` 时不能只用 `includes` 子串：本会话改成带 `\s` 的正则后才命中，说明属性间空白/顺序会变。
