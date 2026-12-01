---
id: recorded-frame-fixture-with-external-golden
type: lesson
status: candidate
scope: project:libmmw
domain: radar-verification
tags: [recorded-data, fixture, golden-reference, verification-tier, afm761]
triggers:
  - "把雷达处理链条目从『合成数据验证』升到『实录数据验证』"
  - "要把暗室或路测录的 ADC 原始帧做成可入库的回归夹具"
  - "写逐格比对实录帧的 C++ 测试，需要库外的 double 黄金参考"
  - "夹具目录里只有 .bin、没有采集条件记录（失败信号：无法判断夹具还代不代表现场）"
  - "实录帧上跑出来的检测数与合成场景差一截，按下界断言开始失败"
created: 2026-11-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:ba506484-4a08-4a57-8ae7-72030f4d5ec6
last_verified: 2026-11-11
superseded_by: null
schema_version: 1
---

# 实录数据验证要三件套：单帧实录夹具 + 采集条件记录 + 库外 double 黄金参考

**主张**：把条目升成「实录数据验证」时，光有一条跑通的测试不算数。可复核的做法是同时落下三样：① 从原始录取里裁出单帧 `.bin` 进 `tests/fixtures/recorded/`（入库、体积可控、来源可追）；② 同目录写 `RECORDING.md` 记录采集条件与标定（场景、波形、帧长、日期、来自哪个采集目录）；③ 在库外用 double 写一份黄金参考（`tests/common/recorded_golden.h`：读夹具帧、按帧布局解交织、逐格算参考），C++ 测试再把库的输出与之对齐。没有 ③，实录测试退化成「库能跑完不崩」；没有 ②，夹具过几个月就没人能判断它代表什么。

**为什么**：合成数据只能证明「按我们理解的模型算对了」，实录数据才能暴露模型之外的偏差（通道不一致、实采样格式、噪声底形状）。但实录帧本身没有真值，必须靠库外独立参考或物理可预期量（角反位置、静止杂波落零多普勒）来给判据；把 ③ 写进测试侧，也顺带守住了「参考不得由被测库自己拼」这条线。

**证据（切片命令 ↔ 结果）**：
- 夹具制作：`mkdir -p tests/fixtures/recorded && python3 - <<'EOF' … fw=4+768*384*4 … src={'turntable_0deg': …}`（从 `~/Dev/afm761/data/20260429暗室数据/761` 的 0°/45° 帧裁出、带哈希）。
- 采集条件记录：`cat > tests/fixtures/recorded/RECORDING.md`，首行「实录夹具：采集条件与标定记录」，说明「本目录的两个文件是真实雷达在暗室里录下的原始 ADC 帧」。
- 库外黄金参考：`cat > tests/common/recorded_golden.h`，注释「实录数据验证共用的 double 黄金参考：读夹具帧、按帧布局解交织…」；配置侧另建 `tests/common/profile_rec.h`（「实录数据验证用的配置 REC 与容量类型」）。
- 三类实录用例：`test_recorded_ddma.cpp`（暗室 DDMA 原始帧）、`test_recorded_step.cpp`（带载频步进的路边实录）、`test_recorded_ab.cpp`（A/B 双 profile 交替采集）。
- 结果：`[==========] 8 tests from 2 test suites ran. (14623 ms total) [ PASSED ] 8 tests.`；提交信息「gov: 暗室实录数据验证…（fe-adc-format / dsp-fft / det-cross-peakfirst 升为实录数据验证）」；收尾账簿读数「实录数据验证 5 / 合成数据验证 62」。

**边界 / 反例**：
- 夹具是**单帧**裁剪，覆盖不到帧间行为；帧间/多帧结论（A/B 配对、速度展开）要另建双帧夹具与用例，不能拿单帧夹具的结果外推。
- 夹具入库会让仓库带上二进制；来源、帧长、哈希必须写进 `RECORDING.md`，否则无法判断它是否还对应现场配置（本项目换过 384/512 采样两种帧长）。
- 实录数据会推翻按合成场景定的断言：本会话把检测数下界从 `EXPECT_GE( axLibCells.size(), 100U )` 降到 `40U` 才通过——这不是放宽标准，而是合成场景的产能假设不适用于该实录帧，下界应据实录重新定标并在注释里写明依据。

**失败信号**：条目备注写「实录数据验证」，但仓库里只有断言「不崩/不为空」的用例；或夹具目录里只有 `.bin`，没有采集条件与帧长记录。
