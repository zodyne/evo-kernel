---
id: remote-probe-timeout-leaves-live-process
type: lesson
status: validated
scope: global
domain: remote-ops
tags: [ssh, windows, timeout, cleanup, camera, probe]
triggers:
  - "通过 ssh 在远端 Windows 机上跑可能卡住的探针（相机/串口/GUI）"
  - "本地命令超时了，但远端 python 还在跑、设备仍被占着（失败信号）"
  - "重试同一设备前要确认远端没有残留进程"
  - "要按命令行找出远端残留的 python/ffmpeg 并结束它"
created: 2026-12-02
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a233eb-74cb-7085-82bb-ddfeccd84ebb
last_verified: 2026-12-02
superseded_by: null
schema_version: 1
related: [matlab-batch-license-probe-hangs-pkill, pyav-dshow-640x480-open-hangs]
---

# 本地超时只杀掉 ssh 客户端：远端探针进程仍活着并占着设备，必须按命令行找 PID 清理

## 主张

`ssh host "python probe.py"` 被本地工具超时中断时，**远端 python 不会跟着退出**。本次每次超时后都能在远端查到仍在运行的探针（`python  -u av_probe.py`、`python  tools\video_probe.py --device "USB Video Device" ...`），它继续持着 dshow 相机句柄。重试前必须先 `wmic process where "name='python.exe'" get processid,commandline` 按命令行匹配找 PID、`taskkill /PID <pid> /F`，再复查一遍确认 CLEAN；否则无法区分「这次又复现了挂死」还是「上一次的残留还堵在那」。

## 为什么

超时是本地 harness 的行为，只关掉 ssh 会话，远端子进程不在同一进程组里被回收（Windows 侧尤其没有 SIGHUP 语义）。残留进程既占设备又占 CPU，会让下一次测量结果不可解释——本次就有一次「先 kill 掉 PID 12304，再来一次」的对照，才能确认 640x480 的挂死是可复现的而不是上一次没退干净。

## 证据

- 一次 240s 超时后：`wmic process where "name='python.exe' or name='ffmpeg.exe'" get processid,commandline` → `python  tools\video_probe.py --device "USB Video Device" --seconds 2 --size 640x480 --fps 30 --out probe_cam_640.mp4`。
- 最小 av 探针超时后同样查到 `python  -u av_probe.py`（`findstr /i av_probe` 命中）。
- 结束方式与复查：`taskkill /PID 12304 /F` → `成功: 已终止 PID 为 12304 的进程`；`taskkill /PID 2672 /F` 同理；随后 `wmic ... | findstr /i video_probe` 输出 `=== kill+reset === CLEAN`。
- 用 `powershell Get-CimInstance Win32_Process | Where-Object {...}` 过滤时出现过 `(no output)`，定位残留以 `wmic ... get processid,commandline` + `findstr` 更可靠。

## 边界

- 本次残留进程是否真的挡住了下一次 open，没有被单独 A/B 证明（清理后 640x480 仍会挂），所以这条只主张「超时≠远端已停」与「重试前必须先清理」，不主张「清理就能修好挂死」。
- `taskkill /IM ffmpeg.exe /F` 这次也用过，但按镜像名杀会连带杀掉无关任务，能按 PID 就别按镜像名。
