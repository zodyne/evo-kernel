---
id: awr2x44p-rx-antialias-not-single-switch
type: lesson
status: candidate
scope: project:afm761-dev
domain: radar-signal-chain
tags: [awr2x44p, anti-alias, if-bandwidth, hpf, adc, aliasing]
triggers:
  - "问 AWR2E44P 有没有抗混叠滤波器、该怎么配（失败信号：去 CLI/驱动里找一个开关）"
  - "某个远距离（如 200 m）的回波在数据里看不到，怀疑被混叠或已被滤掉"
  - "读 datasheet 的 max IF / HPF corner，判断某距离的拍频能不能进 ADC"
  - "想把 20 MHz 中频上限当成可配参数改大"
created: 2026-10-29
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:df649cc6-6b1e-4706-bdee-d4085761b62f
last_verified: 2026-10-29
superseded_by: null
schema_version: 1
related: [radar-derived-param-mhz-hz-unit-slip, afm761-real-sampling-192-positive-freq-bins]
---

# AWR2E44P 的抗混叠不是一个开关：模拟 IF 低通 20 MHz 是硬上限，超过的拍频进不了 ADC

**主张**：AWR2E44P 接收链的抗混叠要分层看，不是「开/关某个抗混叠滤波器」：
① **模拟 IF 低通**：最大 IF = **20 MHz**，datasheet 固定值，软件改不了；拍频超过 20 MHz 的回波在进 ADC 前就被滤掉；
② **HPF 角**：300 / 350 / 700 / 1400 kHz 四档可配（去直流/近距泄漏用）；
③ 其后还有数字可编程滤波层（本切片只看到该层存在，细节被截断，不在本条展开）。
因此「默认配置把某距离的混叠滤掉」是模拟层的必然结果，不是配置漏项；判断该距离能否保留，先算它对应的拍频、再对 20 MHz 上限，而不是去找一个「抗混叠开关」。

**为什么**：把「没有这个配置项」当成「功能缺失」，会去翻 CLI / 驱动 / mmwavelink 找一个不存在的开关，浪费整轮排查；反过来，若误以为 20 MHz 可调，就会写出「把 IF 带宽调大就能看到 200 m 混叠」这类不成立的方案。20 MHz 是器件级硬约束，能动的只有斜率/时序（改变同一距离对应的拍频）和 HPF 档位。

**证据（切片：末条 assistant 结论 + 其前置命令）**

- 结论表原文（切片被截断处之前）：
  `| 模拟 IF 低通 | **20 MHz 最大 IF**（datasheet，固定）；HPF 角 300/350/700/1400 kHz 可配 | 拍频 >20 MHz 在进 AD…`
  表头为「有配置，但要分清三层抗混叠；默认配置会把你说的『混叠距离』滤掉」。
- 前置命令读过对应文档：ICD 抽取（`pdftotext -layout …mmWave-Radar-Interface-Control.pdf /tmp/icd.txt`）后
  `sed -n '9305,9345p' /tmp/icd.txt` → `Table 5.35: Programmable filter DFE sampling rate and max number of taps for xWR294x/x…`；
  `rg -n -i "prog.?filt|anti.?alias|…" …/mmwave_dfp_02_04_17_00` → 命中 `mmwavelink.h:349` 一带的滤波/带宽说明。
- 器件 PDF 抽取：`pdftotext -layout …/webfetch-… /tmp/awr2944p.txt` → `5928 /tmp/awr2944p.txt`，后续 `rg -n -i "MHz/µs|frequency slope|…" /tmp/awr2944p.txt` 在该文本上核对参数。

**边界 / 反例**

- `verified_by: human`：20 MHz 与四档 HPF 角来自会话内 datasheet 抽取后的**结论行**，切片没有保留原始页码/表号；正式引用前回查 datasheet（本条不给页码）。
- 切片在第三层（数字可编程滤波）处截断，该层的 taps/采样率关系、能否旁路，本切片无证据，不要据此条推断。
- 「200 m 被滤掉」依赖当时的斜率配置：同一距离在不同斜率下拍频不同，换波形后要重算，不能把 200 m 当固定结论。
- 本条不涉及 DDMA/TDM 波形层面的距离模糊，只讲接收链滤波。

**失败信号（未来命中即该想起本条）**

- 在 `mmw_cli.c` / `rl_sensor.h` 里搜「anti-alias / 抗混叠开关」，找不到就报「该芯片没有抗混叠」。
- 方案里写「调大 IF 带宽以保留远处混叠」，却没有先核对 20 MHz 是不是硬上限。
- 看到远距离回波消失，先怀疑 FFT/CFAR，而不先算拍频是否已超 20 MHz。
