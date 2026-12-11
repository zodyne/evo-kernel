---
id: pyav-mp4-start-time-and-duration-units
type: lesson
status: validated
scope: global
domain: video-playback
tags: [pyav, mp4, pts, start-time, duration, time-base]
triggers:
  - "PyAV 读自己录的 mp4，首帧时间戳不是 0（失败信号）"
  - "把 container.duration 当微秒除以 1e6 换算秒"
  - "同一段录制在 macOS 上时间正常、在 Windows 上整体偏 0.2s"
  - "要把视频帧时间和另一路数据（雷达帧/日志）按秒对齐"
created: 2026-12-02
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a233eb-74cb-7085-82bb-ddfeccd84ebb
last_verified: 2026-12-02
superseded_by: null
schema_version: 1
related: [pyav-container-seek-lands-on-prior-keyframe]
---

# 自己录的 mp4 也可能不从 0 起、duration 也不是微秒：一律用 stream.time_base 换算并减 start_time

## 主张

不要假设 mp4 的首帧 PTS 是 0、`duration/1e6` 就是秒。同一套 PyAV 录制：Windows 侧产出 `start_time=2048`、`time_base=1/10240` → 首帧在 **0.2s**，帧时间序列 `2048→0.2, 3072→0.3, 4096→0.4 ...`；macOS 侧首个时间点是 `0.0`。同一个 Windows 文件打印出的 `duration=8192`，配 `time_base=1/10240` 是 0.8s，按微秒 `/1e6` 会算成 0.008s。正确换算是 `t = (pts - start_time) * stream.time_base`，duration 同理（先确认它是容器时基还是流时基）。

## 为什么

dshow → mp4 这条链路的 muxer 会带一个非零起始偏移（本例 0.2s），容器层 duration 的单位取决于它是从容器还是流上取的。任何「帧号 × 1/fps」「pts/1e6」「duration/1e6」的写法在两个平台上会得到不同基准的时间轴，直接把视频和雷达/日志对齐结果整体平移，而且平移量看起来像随机误差。

## 证据

- Windows 侧（同一 recorder 录出的文件）：`start_time 2048 time_base 1/10240 duration 8192 [(2048, 0.2), (3072, 0.3), (4096, 0.4), (5120, 0.5), (6144, 0.6), (7168...`。
- macOS 侧同流程：`size 2820 frames 15 rates 10 duration 1.5 time_base 1/10240 times [0.0, 0.1, 0.2, 0.3, 0.4] ... 1.4`。
- 播放器里曾经直接用 `float(self._container.duration) / 1e6` 再去减偏移（`_start_offset_s = max(...)`），这类写法在上面那个 Windows 文件上单位就不成立。

## 边界

- 不能反推「Windows 录出来一定偏 0.2s」：偏移由 muxer/设备启动时序决定，每次 open 后读 `start_time` 与 `time_base` 再换算。
- 切片只给了这两个文件的数值，没有覆盖无偏移的 Windows 文件，也没有证明 duration 字段在容器层与流层的差异来源。
