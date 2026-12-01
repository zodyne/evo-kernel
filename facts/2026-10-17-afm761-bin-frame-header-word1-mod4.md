---
id: afm761-bin-frame-header-word1-mod4
type: fact
status: validated
scope: global
domain: radar-io
tags: [afm761, bin-format, frame-header, frame-counter, parser]
triggers:
  - '解析 AFM761 原始 ADC .bin，想用帧头第二个 u16 做帧号/丢帧/对齐'
  - 'xxd 看到 AFM761 帧头 word1 在 4,1,2,3 之间循环，怀疑帧乱序'
  - '拼接多个 AFM761 .bin 文件，需要判断文件起始帧或连续性'
  - '写 AFM761 读取器，帧头字段含义未定'
  - '按单调帧号假设做丢帧检测，结果每 4 帧报一次回绕（失败信号）'
created: 2026-10-17
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:4659f9da-ed5f-494e-9192-782aee490173
last_verified: 2026-10-17
superseded_by: null
schema_version: 1
related: [spc865-frame-counter-tt-phase-not-always-1, spc865-bin-frame-layout-verified, afm761-real-sampling-192-positive-freq-bins]
---

# AFM761 .bin 帧头第二个 u16 是 4 帧循环值，不是单调帧号

## 主张

AFM761 原始 ADC `.bin` 的帧头里，第二个 u16 在连续帧上按 `4,1,2,3,4,1…` 循环（周期 4），不是单调递增的全局帧号。解析器/丢帧检测不要拿它当帧索引或"文件从第 1 帧开始"的判据；要判连续性就按 4 取模，或改用文件内帧偏移/帧长。

## 为什么

这个字段每 4 帧回绕一次。把它当帧号会得到两个假故障：① 每 4 帧误报一次回绕/丢帧；② 文件第一帧恰好是 4 时，误判首个帧头损坏或文件从中间开始。实测文件从 4 开始（帧 0 word1=0004），随后才 1,2,3。

## 证据（切片命令 ↔ 结果）

- 帧头原始字节（`761_0_2026-04-29-11-50-41_0.bin`，`235930400` 字节）：
  `00000000: aa55 0400 0000 55aa 3d00 0900 5b00 0`
- 逐帧读第二字（同一文件，帧 0–5）：
  `frame 0 word1=0004  frame 1 word1=0001  frame 2 word1=0002  frame 3 word1=0003  frame 4 word1=0004  frame 5 word1=0001`
- 同一采集批次的其他文件（761/0、761/30、761/45…）每文件均为 `235930400` 字节；本条只验证了 761/0 这一文件的连续帧头。

## 边界

- 只实测了一个文件/一批 2026-04-29 暗室采集；换固件、换波形或换目录后先重新 xxd 验证周期，不要把"4"当协议常量。
- 该字段的语义（帧内相位计数 / TX 序号 / 其他）未在切片里证实；本条只断言"它是周期 4 的循环值，不是单调帧号"，不要据此推断发射通道映射。
- 若确实需要全局帧序，优先用"文件内偏移 ÷ 帧长"或采集侧日志；用这个 u16 只能做模 4 的一致性检查。
