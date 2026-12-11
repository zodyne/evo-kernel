---
id: pyav-dshow-640x480-open-hangs
type: lesson
status: validated
scope: global
domain: video-capture
tags: [pyav, dshow, windows, camera, hang, opencv]
triggers:
  - "Windows 上用 PyAV av.open(..., format='dshow') 打开 USB 摄像头/采集卡"
  - "av.open 不返回也不报错，本地命令超时但远端 python 进程还活着（失败信号）"
  - "同一台相机 ffmpeg CLI 或 OpenCV 能读帧，PyAV 却打不开或报 Errno 5"
  - "要给跨平台摄像头采集选后端（PyAV 还是 OpenCV）"
created: 2026-12-02
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a233eb-74cb-7085-82bb-ddfeccd84ebb
last_verified: 2026-12-02
superseded_by: null
schema_version: 1
related: [opencv-dshow-default-negotiates-5fps, camera-probe-with-synthetic-source-first]
---

# 640x480@30 请求下 PyAV 的 dshow 打开会挂死，同一设备 OpenCV 能读帧

## 主张

在这台 Windows VM（相机 `USB Video Device`，Logitech VID 046D:0825）上，**以 640x480@30 打开 dshow 时 PyAV 会挂死**：不返回、不抛异常、进程常驻；同一设备用 OpenCV `VideoCapture(0, CAP_DSHOW)` 能打开并连续读帧。反例是 1280x720：同一探针用 PyAV 能打开（`opened: 1280x720, codec mjpeg`）。因此 Windows 采集要留 OpenCV 后端，且 `open` 必须带超时，不能靠「调用返回异常」判断失败。

## 为什么

dshow 的 open 是在驱动/滤镜图里等设备，失败时不保证返回 `OSError`——本次先出现过一次 `OSError: [Errno 5] I/O error`，之后就变成纯挂起（240s / 60s / 45s 都超时）。把「有没有抛异常」当作可用性判据，会得到「PyAV 没报错所以只是慢」的错误结论，并让整条命令被外层超时杀掉。换成 OpenCV 后端后同一分辨率立刻可读，说明卡点在 PyAV 的 dshow 输入路径，不是相机或分辨率本身。

## 证据

- 640x480@30 首次失败：`open failed: OSError: [Errno 5] I/O error`；重试变 `Command timed out after 240 seconds`，再用 `--seconds 2` 缩到 45s/60s 仍超时。
- 最小复现（绕开应用代码）：`python -u -c "import av; print('before'); c=av.open('video=USB Video Device', format='dshow', options={'video_size':'16...` → `Command timed out after 60 seconds`。
- 同一时刻 OpenCV 成功：`isOpened True size 640.0 480.0 fps 30.00003000003 read 0 True (480, 640, 3)`。
- 1280x720 下 PyAV 可开：`source: video=USB Video Device (dshow), requested 1280x720 @ 30 fps opened: 1280x720, codec mjpeg`。
- 停掉 PyAV 后端、改走 OpenCV 后，同一台机 `--backend opencv` 能正常起采集（见 related 的 5fps 条目）。

## 边界

- 只证明这台 VM + 这个相机 + 640x480@30 这一组合；不能推出「PyAV 的 dshow 普遍不可用」。
- 1280x720 那次只保留了 `opened: ...` 一行，是否录满 2s 未被切片保留，不能据此说 720p 完全正常。
- 未验证换成 `-rtbufsize`/`framerate` 之外的 dshow 选项能否让 640x480 恢复；本次直接换了后端。
