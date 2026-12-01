---
id: open-source-hardware-purchasability-grep-commercial-keywords
type: lesson
status: candidate
scope: global
domain: open-hardware
tags: [open-hardware, purchasability, grep, cost, aeris-10, procurement]
triggers:
  - "评估一个开源硬件项目能不能直接买到成品/套件"
  - "被问『这块板子/整机哪里能买、大概多少钱』，手上只有仓库源码和文档"
  - "rg 价格关键词命中 `## Resource Cost`（FPGA 资源占用）被当成报价信息（失败信号）"
  - "开源硬件仓库全库搜不到购买链接，要判是『确实没有销售渠道』还是『关键词没覆盖到』"
  - "README 只写了 open-source / low-cost，据此回答『便宜、好买』（失败信号）"
created: 2026-09-25
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:e081555c-58f7-415f-9e46-307aea621e82
last_verified: 2026-09-25
superseded_by: null
schema_version: 1
related: []
---

# 判断开源硬件项目能否买到成品：全库 grep 商业可得性关键词，命中只剩 FPGA 资源占用/README 营销词即无销售渠道

**主张**：面对「这个开源硬件项目能不能直接买」的问题，先在整个仓库跑一条商业可得性 grep
（`crowdsupply|kickstarter|for sale|buy|purchase|price|cost|$[0-9]|USD|€`，排除 `*.v`/`*.csv` 等大体积噪声源）。
**判读看命中内容而不是命中数量**：若全库只命中 (a) 固件/算法文档里的 `## Resource Cost`（**FPGA 资源占用**，
不是钱）和 (b) README 里的 `open-source, low-cost` 这类营销形容词，则该仓库内**不存在**销售/众筹/报价入口，
可得性只能走「按开源资料自打板 + 自行采购焊接」。

## 证据（本会话，命令 ↔ 结果）

- `cat README.md | head -150 && find . -path ./.git -prune -o -type d -print | head -80 && du -sh .`
  → `# AERIS-10: Open Source Pulse Linear Frequency Modulated Phased Array Radar [![Hardware: CERN-OHL-P](https://img.shield…`
  （项目自述开源 + CERN-OHL-P 开源硬件许可，均不含销售信息）
- `rg -i -n "crowd ?supply|kickstarter|for sale|buy|purchase|price|cost|\$[0-9]|USD|€" --glob '!*.v' --glob '!*.csv'`
  → 全库只有两处命中（切片里合并为一行）：
  `./9_Firmware/9_2_FPGA/adc_clk_mmcm_integration.md:47:## Resource Cost` 与 `./README.md:11:AERIS-10 is an open-source, low-cos…`
- `sed -n 150,400p README.md; ls "4_Schematics and Boards Layout/4_7_Production Files" …`
  → README 的组装流程起点是 `### Hardware Assembly 1. **Order PCBs**: …` —— 官方路径就是自己下单打板
- 末条 assistant 结论 → 「**没有现成的套件或整机可以买，只能按开源资料自己打板、采购、焊接**」

## 边界 / 反例

- grep 只覆盖**本仓库文本**：它证伪的是「仓库内没有购买入口」，不能证伪「第三方/厂商有成品」；
  说「完全买不到」时需要限定在「仓库资料内无渠道」。
- `cost` 在 FPGA 工程里**高频指资源占用**（LUT/BRAM/DSP 开销），是本类搜索的稳定假阳性；
  另一个高频假阳性是 README 的营销词（`low-cost` / `low-cost` 级形容词）——两者都不能当价格证据。
- 反向情形同样成立：若命中 `Crowd Supply` / `Kickstarter` / 报价页链接，则「能买」的结论必须落到该链接，
  并注明是现货还是众筹（未发货），别把项目开源程度当成可得性。
