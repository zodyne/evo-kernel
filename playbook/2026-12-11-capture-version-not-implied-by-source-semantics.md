---
id: capture-version-not-implied-by-source-semantics
type: lesson
status: validated
scope: project:afm761-dev
domain: radar-waveform
tags: [read-only-recon, provenance, capture-bin, firmware-semantics, scoping]
triggers:
  - "被要求按固件源码解释某个 .bin 录包的波形语义（快/慢子帧交替、折叠速度周期、不模糊范围）"
  - "结论准备写『该录包就是 fw-vX.Y.Z 采的』，而证据只有源码阅读（失败信号）"
  - "只读核查固件语义，产出要给下游做录包分析当输入"
  - "有人拿源码语义反推录包参数，问『录包与固件是否一致』"
  - "交付里要分开写『代码这么实现』与『这份数据就是这么采的』"
created: 2026-12-11
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:01a25f5a-755a-7065-b303-6a98fb18f1c9
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [firmware-semantics-pin-to-tag-via-subtree-diff, ccm-afm761-preset-from-bin-not-dirname, mat-file-header-provenance-check]
---

# 源码语义只回答「固件怎么解释这种波形」，不能反推某个 .bin 录包由该版本产生

**主张**：只读读固件源码，能给出的结论是"该版本固件对这类波形的语义"（子帧结构、配置项、折叠速度周期/不模糊范围怎么算）；它**不能**顺带证明手上那份 `.bin` 录包就是该版本采的。交付里必须把这两件事分成两句：前者可引 `file:line`，后者要录包自身的版本戳/采集侧证据；拿不到就明写"未确认"。

**为什么**：录包是数据，版本归属是元数据问题；源码里不存在任何字段能描述"某个具体文件出自哪次构建"。一旦把语义结论写成"该录包为 fw-v1.4.0"，下游就会把固件的参数当真值去校对数据，错了也查不出来——错在归属，不在语义。

**证据（切片命令 ↔ 结果）**
- 首条 user：`只读调查，不改文件、不读数据或跑点云分析…核查生产快波形 afmccmdual 的逐点速度扩展语义，供分析用户点名的静态录包 …/afm761_B_20261210_101612_491316.bin` —— 任务是"给录包分析提供语义输入"，不是"归属该录包"。
- 切片命令区只有 3 条命令，全部是 `git -C /Users/zodyne/Dev/afm761-dev …` 与一段 `python3 -c …` 定点/浮点换算探针；没有任何读取该 `.bin` 的命令，`## 写/改文件` 段为空。
- 末条 assistant 自陈边界：`只读核查了固件和协议，未读取录包、未运行点云分析、未改文件`，并明写 `这些语义不能反过来证明录包就是该版本`。

**边界 / 反例**
- 本条只主张"别把语义当归属证据"，**不**主张录包无法归属：读帧头/采集元数据、对照采集时间与构建记录，可能可以给出归属。
- 反过来也不成立：录包版本未确认，不等于语义核查没价值——语义仍是解读数据的前提，只是不能顶替归属那句话。
- `verified_by: human`：切片里没有能证明"该 .bin 缺版本戳"的命令，只有人的判断与"未读取录包"这一事实。

**失败信号（未来命中即该想起本条）**
- 语义报告里出现"该录包为 fw-vX.Y.Z"这类断言，证据却全是源码引用。
- 下游拿源码语义当"录包参数真值"去反查字段，发现对不上就怀疑解析器。
- 交付里只有一句"以下语义适用于该录包"，没有把"代码怎么实现"与"这份数据怎么采的"分开写。
