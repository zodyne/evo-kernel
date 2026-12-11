---
id: opencv-dshow-default-negotiates-5fps
type: lesson
status: validated
scope: global
domain: video-capture
tags: [opencv, dshow, windows, camera, fps, fourcc, mjpg]
triggers:
  - "OpenCV VideoCapture(CAP_DSHOW) 打开 USB 相机只拿到 5fps（失败信号）"
  - "ffmpeg 说这个分辨率支持 30fps，OpenCV 实际只有 5fps"
  - "录出来的 mp4 是 fps=5.0，比预期低"
  - "要在 640x480 下拿到 30fps 采集"
created: 2026-12-02
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a233eb-74cb-7085-82bb-ddfeccd84ebb
last_verified: 2026-12-02
superseded_by: null
schema_version: 1
related: [pyav-dshow-640x480-open-hangs, camera-probe-with-synthetic-source-first]
---

# OpenCV 的 dshow 默认只协商到 5fps：要 30fps 得显式设 FOURCC=MJPG

## 主张

在这台 Windows VM 的 `USB Video Device` 上，OpenCV 用 `CAP_DSHOW` 打开 640x480 时**默认落在 5fps**（`opened: 640x480 @ 5.0 fps (backend=opencv)`，录出的 `mmwave_video_*.mp4` 也是 `fps 5.0 dur 0.6`），而同一 pin 的 yuyv422 上限是 640x480@30。改法是 open 后显式设 `CAP_PROP_FOURCC = cv2.VideoWriter_fourcc(*"MJPG")`，再按 640x480@30 复测。

## 为什么

`VideoCapture` 不设 FOURCC/尺寸时把选择权交给 dshow，驱动会挑一个它能稳跑的默认格式与帧率，结果与「该分辨率最大支持多少」无关。只看 ffmpeg `-list_options` 的 max fps 会以为 30fps 已到手，实际录出来是 5fps；后续所有「视频比雷达慢/回放时长对不上」的现象都被这个 1/6 的帧率污染。

## 证据

- 默认协商：`camera: 'USB Video Device', 640x480 @ 5 fps, backend=opencv` / `opened: 640x480 @ 5.0 fps (backend=opencv)`。
- 落盘结果同样是 5fps：`mmwave_video_20261202_120428.mp4  file ... size (640, 480) fps 5.0 dur 0.6`。
- 设备能力查询（ffmpeg CLI）：`pixel_format=yuyv422  min s=640x480 fps=5 max s=640x480 fps=30`；`min s=1280x720 fps=5 max s=1280x720 fps=7.5`。
- 补 FOURCC 后复测：补丁命中 `cv2.CAP_PROP_FOURCC, cv2.VideoWriter_fourcc(*"MJPG")`，随后探针以 `=== camera 640x480@30 MJPG ===` 运行，Windows 侧 `tests/test_video.py` 5 passed。

## 边界

- 切片只保留了 MJPG 复测的输出开头（`camera: ...` 被截断），「跑到 30fps」的读数是靠运行标签 + 随后通过的 Windows 视频测试旁证，没有逐字保留 `@ 30 fps` 那一行。
- 只适用于 dshow（Windows）。macOS/AVFoundation 上的默认协商未取证。
