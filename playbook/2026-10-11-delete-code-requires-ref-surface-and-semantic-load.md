---
id: delete-code-requires-ref-surface-and-semantic-load
type: bullet
status: validated
scope: global
domain: code-audit
tags: [删代码, 引用面, 语义承重, 死代码, 等价性]
triggers:
  - "准备按「这类文件看起来是上位机/工装/非核心」整体删除一批代码"
  - "删代码前只看了依赖图（谁 import 谁），没扫注释与文档里的按名引用"
  - "保留侧源码注释里写着「参数保持和某脚本一致」——删了会留下指向不存在文件的锚点"
  - "要证明某类文件真的可以删（需要扫全引用面 + 逐文件等价性比对）"
created: 2026-10-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: capture-2026-10-11-05-52-32-754-qp3q + capture-2026-10-11-12-52-13-268-0vr8
last_verified: 2026-10-11
superseded_by: null
schema_version: 1
related: [dead-code-ref-scan-must-cover-tests-and-archive-docs]
---

# 删整类「非核心」代码：先扫全引用面，再用保留侧注释里的按名引用找语义承重关系 —— 只看依赖图会漏

## 删除顺序

删除代码前的顺序：①扫全引用面（构建链/测试/脚本/文档）②逐文件等价性比对（cmp 计数 + 独有内容检查）③才判断可删性。按'这类文件看起来是上位机/工装'做整体分类会误删承重件——afm761-dev 实测：初判可整体删除的 Python 主机侧工具里，采集基线与回归门禁是 MATLAB 侧无等价物的闭环手段，删了会断掉下一轮优化的验证通路。

## 语义承重：依赖图看不见的那一层

删除整类'非核心'代码前，必须 grep 被保留代码里的按名引用：保留侧的注释可能已确立'以它为权威'的关系。afm761 实测——准备把 MATLAB 当'与嵌入式无关的上位机'整类删掉时，固件 C 源码 dss_cm4/objectdetection.c:115/139 明文写着'参数保持和 MATLAB xx 脚本一致'，设计文档也声明以某个 .m 为实现依据；只看依赖图（谁 import 谁）会漏掉这种语义承重关系，而它一旦漏掉，删完就只剩注释里一个指向不存在文件的锚点。做法：对每个待删类别，用类内文件名/特征串去 grep 保留侧（源码注释、文档、测试）。
