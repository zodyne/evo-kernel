---
id: pyav-container-seek-lands-on-prior-keyframe
type: lesson
status: validated
scope: global
domain: video-playback
tags: [pyav, mp4, seek, keyframe, player]
triggers:
  - "用 PyAV 的 container.seek() 定位到某一时刻再取帧/截图"
  - "seek 到 t 秒，解出的第一帧 frame.time 比 t 小（失败信号）"
  - "视频回放要精确跳到某个时间点，或要把视频帧和另一路数据对齐"
  - "seek 目标落在两个关键帧之间"
created: 2026-12-02
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a233eb-74cb-7085-82bb-ddfeccd84ebb
last_verified: 2026-12-02
superseded_by: null
schema_version: 1
related: [pyav-mp4-start-time-and-duration-units]
---

# `container.seek()` 落到目标之前的关键帧：seek 1.00s 解出来是 0.800s

## 主张

PyAV 的 `container.seek()`（默认 flags）把解复用位置移到**目标时间之前最近的关键帧**，不等于目标时间。1080p30 的 h264 mp4 上实测：`seek 1.00s` 之后第一帧 `frame.time = 0.800s`，差 0.2s。要「跳到 t 秒」必须继续 `decode` 到 `frame.time >= t` 再显示，并把握好实际落在哪一帧回传给 UI（进度条/时间码不能用请求值）。

## 为什么

mp4 只能从关键帧开始解码，seek 是「跳到最近的前一个关键帧」，之后还要顺序解到目标帧。把 seek 的返回值或请求时间当成当前帧时间，会让回放时间码、视频/雷达对齐、截图时刻全部系统性偏早，而且偏移量随 GOP 长度变化（本例 6 帧 = 0.2s），看起来像「偶尔差一点」而不像 bug。

## 证据

- 同一容器连做两次 seek：`stream h264 1920 1080 avg_rate 30 time_base 1/15360 seek 0.00s -> frame.time 0.000s pts 0 seek 1.00s -> frame.time 0.800...`（`time_base` 1/15360，帧间隔 512 tick = 0.0333s）。
- 播放器侧实现后按「实际落点」回报：`frames 15 dropped 0 size 2134 duration 1.5 last 1.4 seek .8 0.8`（请求 0.8、实际 0.8），说明回传的是解码后的 `frame.time`，不是请求值。

## 边界

- 偏移量由编码 GOP/关键帧间隔决定，0.2s 不能当常数；换文件必须重新实测。
- 切片没有覆盖「seek 超过 duration」的行为，别据此推断末尾夹取规则。
