---
id: doa-frameprocess-pointwise-io-contract
type: lesson
status: candidate
scope: project:algommw
domain: dsp
tags: [doa, dml, music, frame-process, aliasing, metadata]
triggers:
  - "改动 / 审查 core/src/dpu/doa/{dml,music}.c 的帧级 Process（一次处理多个检测点）"
  - "阈值内多检测同时在场时，DOA 输出点的 range / SNR / 噪声与输入对不上（失败信号）"
  - "输入数组与输出数组共用同一 Cloud_t / Point_t 缓冲，逐点写回输出"
  - "给 DML / MUSIC 补帧级多检测测试，需要一条能同时抓覆盖与漏拷的断言"
created: 2026-10-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:56a5d599-ed79-46bb-9192-d0243f2ff58e
last_verified: 2026-10-08
superseded_by: null
schema_version: 1
---

# DML / MUSIC 帧级 Process 的逐点契约：输出不得覆盖未读输入，range / SNR / 噪声必须原样继承

**主张**：DOA 变体的帧级 `Process`（一次处理多个检测点）必须守住两条逐点契约：① 输入缓冲不得与输出缓冲共用 —— DML 在逐点写回时覆盖了尚未读取的输入；② 每个输出点必须原样继承对应检测点的 range / SNR / 噪声 —— MUSIC 漏拷。任一条不成立，多检测同时在场时输出就会错位 / 丢元数据。

**证据（本会话命令 ↔ 结果）**：
- 新增帧级集成测试 `doa_process`，断言每个输入检测在输出里各出现固定次数；未修复代码上按预期失败：`Assertion failed: (aulCount[ j ] == 2U), function vTestDmlProcess, file test_doa_process.c,`。
- 修复 `dml.c` / `music.c` 后：`100% tests passed out of 25`。
- 提交信息：`c56ada7 fix(doa): DML 输入输出共用数组被覆盖 + MUSIC 漏拷 SNR/噪声,补帧级测试`。

**边界 / 反例**：
- 本会话只覆盖 DML / MUSIC 的帧级路径；beam 等变体是否共用同类缓冲、是否有同款漏拷，切片里没有验证。
- 「每个输入出现 N 次」的计数断言能抓点数错位，但抓不到 range / SNR / 噪声是否真的原样继承——那需要逐字段断言，不能只靠计数。
- 单检测场景下共用数组 / 漏拷可能不表现，测试必须构造同帧多检测（本会话用双目标）。
