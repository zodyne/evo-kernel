---
id: pyav-no-usable-encoder-is-float-not-codec
type: lesson
status: validated
scope: global
domain: video-encoding
tags: [pyav, h264, encoder, error-message, fraction]
triggers:
  - "PyAV 编码抛 RuntimeError: no usable H.264 encoder，想装编码器/换封装"
  - "报错尾部带 'float' object has no attribute 'numerator'（失败信号）"
  - "给 PyAV 编码器传 frame rate / time_base / bit_rate"
  - "同一台机上 ffmpeg 明明有 libx264 / h264_videotoolbox"
created: 2026-12-02
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a233eb-74cb-7085-82bb-ddfeccd84ebb
last_verified: 2026-12-02
superseded_by: null
schema_version: 1
related: [pyav-mp4-start-time-and-duration-units]
---

# `no usable H.264 encoder` 常是外层兜底文案，真因在冒号后：float 被当 Fraction 用

## 主张

PyAV 抛 `RuntimeError: no usable H.264 encoder: 'float' object has no attribute 'numerator'` 时，**不要去找编码器**：这台机器的 `h264_videotoolbox` 和 `libx264` 都可用，真正失败的是参数类型——PyAV 的 rate/time_base 路径要求 `Fraction`，传 `float` 会在 codec open 内部取 `.numerator` 时抛 `AttributeError`，被「逐个试编码器」的循环捕获后统一包装成「没有可用编码器」。判据是冒号后面那段异常：它才是原始错误。

## 为什么

同一个 recorder、同一台机器，改掉参数后立刻成功（`codec h264_videotoolbox frames 3 error None`），说明编码器自始至终没缺过。顺着 `no usable H.264 encoder` 去查 ffmpeg 构建、装 openh264、换 mkv 容器，都是往错误方向使劲；正确动作是把冒号后的原始异常当真因，检查传进去的 rate/bit_rate 是不是 int/Fraction 之外的 float。

## 证据

- 首跑失败：`✗ ERR RuntimeError: no usable H.264 encoder: 'float' object has no attribute 'numerator'` + traceback。
- 同一 recorder 下一次运行：`codec h264_videotoolbox frames 3 error None size 1224 player (320, 240) 10.0 0.3 ...`。
- 继续跑通落盘/回放：`frames 15 dropped 0 size 2134 duration 1.5 last 1.4 seek .8 0.8`。
- 探针侧两种编码器都真实可用：`saved 90 frames (h264_videotoolbox), 0.94 MB`、`saved 90 frames (libx264), 0.31 MB`。

## 边界

- 真缺编码器时也会抛同一句 `no usable H.264 encoder`（冒号后没有具体异常，或异常是「codec not found」）。区分办法是看冒号后有没有本次这种 `AttributeError`/`TypeError`。
- 切片只保留了修复后的成功输出，没有保留改成 `Fraction` 的那一行 diff，因此「把 float 换成 Fraction」是按异常语义给出的修法，未逐字取证。
