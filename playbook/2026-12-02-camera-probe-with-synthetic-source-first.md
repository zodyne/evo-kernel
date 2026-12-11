---
id: camera-probe-with-synthetic-source-first
type: lesson
status: validated
scope: global
domain: video-capture
tags: [probe, camera, lavfi, testsrc2, windows, headless]
triggers:
  - "给应用加摄像头/音视频采集，要在一台远端 Windows 机上验收"
  - "目标机没接相机，起 GUI 什么都看不到（失败信号）"
  - "分不清是设备枚举、驱动打开，还是编码/显示坏了"
  - "要写一个不依赖 GUI 的采集探针"
created: 2026-12-02
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a233eb-74cb-7085-82bb-ddfeccd84ebb
last_verified: 2026-12-02
superseded_by: null
schema_version: 1
related: [pyav-dshow-640x480-open-hangs, opencv-dshow-default-negotiates-5fps]
---

# 采集链路先做成三段式 CLI 探针（--list / --testsrc / --device），再动应用代码

## 主张

给摄像头功能排障时，先把采集做成**不依赖 GUI 的三段式探针**：`--list` 枚举设备、`--testsrc` 用 lavfi `testsrc2` 合成源跑通「帧 → 编码 → 落盘 → 回放」、`--device` 才打真机。三段分别取证后，问题会自动分层：列不出设备=枚举/驱动没装，合成源能跑而真机挂=dshow 输入层，真机出帧但显示不出=UI 层。本次正是靠这条顺序把「没接相机」和「640x480 打开挂死」分开，没在 GUI 里瞎试。

## 为什么

GUI 采集把四个环节（枚举、open、取帧、渲染）耦合在一个进程里，失败时只有一句「黑屏」。合成源把后三个环节钉死为已验证，剩下唯一变量就是设备；而且合成源在无相机的机器上也能跑，可以先在远端验证依赖是否装齐（PyAV/OpenCV/编码器）。

## 证据

- 枚举段：`--list` → `No camera devices found.` + PnP 列表；相机插上后同一命令变成 `USB Video Device` / `=== viewer list === USB Video Device`。
- 合成源段（无相机可用）：`source: testsrc2=size=640x480:rate=30 (lavfi), requested 640x480` → `opened: 640x480, codec wrapped_avframe` → `captured 60 frames in 2.07s (29.0 fps)`；Windows 侧同样能跑：`PyAV 19.0.2 source: testsrc2=...` → `captured 10 frames in 1.08s (9.2 fps) saved 10 frames`。
- 真机段：1280x720 能 `opened: 1280x720, codec mjpeg`，640x480 则 `OSError: [Errno 5] I/O error` 直到超时（见 related）。

## 边界

- 合成源只覆盖「管线能跑」，不覆盖驱动/设备；`--testsrc` 通过不能当作相机可用。
- 三段式探针的输出仍需带帧数/帧率/文件大小这类可核对的量，否则「跑通了」还是主观判断；本次探针打印了 `captured N frames in X s (Y fps)` 与落盘大小。
