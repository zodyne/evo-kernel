---
id: ccm-ccm-abbrev-is-ddma-stepped-carrier-fmcw
type: fact
status: validated
scope: project:ccm
domain: radar-waveform
tags: [ccm, ddma, stepped-frequency, fmcw, terminology]
triggers:
  - "在 ccm 的代码/文档里遇到 CCM 缩写，要向外解释这是哪种波形"
  - "想拿 'chirp carrier modulation' 当标准术语去查文献或写引用（失败信号：文献里查不到这个名字）"
  - "核对 ccm 波形结构：帧内 FMCW / chirp 间载频步进 / 慢时间 DDMA 编码各管什么"
  - "核对 4 TX / 6 子带 / 2 空带 这组数属于哪一级编码"
  - "把 ccm 的不模糊速度/合成带宽数字（±34.79 m/s）与波形参数对上"
created: 2026-10-28
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:dfe37a56-d101-48fc-baf0-3e1e44228ba2
last_verified: 2026-10-28
superseded_by: null
schema_version: 1
related: [source-term-mismatch-downgrades-citation-support, ccm-frame-freq-drift-4vb-not-2vb]
---

# ccm 的 “CCM” 是 DDMA + 载频步进，不是文献标准术语

**主张**：这个项目的 “CCM” 指 **DDMA-CCM**：chirp 内 FMCW + chirp 间载频步进（CCM）+ 慢时间 DDMA 相位编码，配置上是 4 TX / 6 子带 / 2 空带。文献里没有 “chirp carrier modulation” 这个标准术语，对应的通常叫 **stepped-frequency FMCW / stepped-carrier FMCW**——所以拿 `chirp carrier modulation` 去检索或当引用术语会落空，应换这两个词去查。

**为什么**：三个维度同时叠加（帧内宽带 FMCW、帧内 chirp 间载频步进合成带宽、慢时间 DDMA 编码分 TX）会让“CCM”在读数、解模糊、子带解调上各自有一套口径；先固定术语与三维度分工，后面看 `不模糊速度 ±34.79 m/s`（±34.57 m/s 按有效载频）和“CCM 合成带宽”这两行参数时才知道它们各自属于哪一级。

**边界**：本条是会话末条结论 + 文档/代码阅读的产物，没有对文献做检索验证（切片里没有文献检索命令）。如果要写“某文献支持 CCM 这个术语”，必须先用 `stepped-frequency FMCW` / `stepped-carrier FMCW` 实检，不能凭这条断言。

**证据（切片命令 ↔ 结果）**：
- 末条 assistant（切片原文）：「当前项目的 “CCM” 实际是 **DDMA-CCM**：chirp 内 FMCW + chirp 间载频步进（CCM）+ 慢时间 DDMA 相位编码（4 TX / 6 子带 / 2 空带）。文献里没有 “chirp carrier modulation” 这个标准术语，它对应的通常叫 **stepped-frequency FMCW / stepped-carrier FMCW**」
- `grep -rn "不模糊速度|合成带宽|细距离模糊" docs/*.md README.md` → `docs/在线仿真与CCM导读.md:50:| 不模糊速度 | ±λ·prf/4（按有效载频 ±c·prf/(4f_eff)） | ±34.79 m/s（±34.57 m/s） |`、`docs/在线仿真与CCM导读.md:54:| CCM 合…`（合成带宽行）——说明参数表按“CCM = 步进载频 + 合成带宽”来组织。
- 代码侧 `grep -n "chirp_step_hz|def is_ccm|def fine_range_resolution_m|def fine_ambiguity_range_m"` 在该切片里**无输出记录**：符号名这一层没有留下证据，本条只到“文档参数表 + 会话结论”这一级。
