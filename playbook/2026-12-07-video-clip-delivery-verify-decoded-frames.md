---
id: video-clip-delivery-verify-decoded-frames
type: lesson
status: validated
scope: global
domain: media
tags: [ffmpeg, ffprobe, video, verification, deliverable]
triggers:
  - "把 ffmpeg 截段出来的视频作为交付附件/归档材料，准备报『已就绪』"
  - "附件清单只写了文件名与字节数，收件人无法复核截段有没有被截短（失败信号）"
  - "ffprobe 的 nb_frames 缺失或与 duration×r_frame_rate 对不上，想确认到底解出多少帧"
  - "要证明截段首尾画面确实落在指定时间点，而不是前/后一段"
  - "批量截段后想用一个可复核的量替代『打开看一眼』"
created: 2026-12-07
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24641-b29e-7085-8876-7d6fd731be9a
last_verified: 2026-12-07
superseded_by: null
schema_version: 1
related: [ffmpeg-batch-remux-verify-with-ffprobe, count-only-acceptance-gates-miss-value-drift]
---

# 截段视频交付前用「解码帧数 + 首尾帧对照图 + 三列清单」验收，而不是只报文件大小

## 主张

把 ffmpeg 截段视频当交付附件前，验收要落到解码层：用 `ffprobe -count_frames` 取**实际解码帧数**，与 `r_frame_rate × duration` 交叉核对；再把各段起点抽成的单帧拼成对照图目视确认段落没抽错；随附清单同时写「时长 / 字节 / 解码帧数」三列，让收件人能独立复核。

## 为什么

`format=duration` 与文件字节数都是容器/文件系统自报的量，二者自洽并不能说明这段里到底有多少帧被解出来；`-count_frames` 走的是解码路径，给出的是内容侧计数，可以和源流的帧率×时长对上（本例 41 fps × 22 s = 902）。把三个量并列写进清单，复核者不需要重跑 ffmpeg 也能看出某一段是不是被截短了。

## 证据（切片命令 ↔ 结果）

- 源流属性（对 `results/filter_scenes/*/video.mp4` 逐个 ffprobe）→ `codec_name=h264|width=1300|height=700|pix_fmt=yuv420p|r_frame_rate=41/1`。
- `for path in /tmp/pcf-craft-videos-20261205/*.mp4; do … ffprobe -v error -count_frames -show_entries …` → 对每个暂存片段输出完整 JSON（含 `stream_groups` 等段）。
- `python3 /tmp/pcf-craft-videos-20261205-check/build_manifest.py` → `/tmp/pcf-craft-videos-20261205/01_80m_training_anchor.mp4: 22.000000s, 2,466,378 B, h264/yuv420p, 1300x700, 902 decoded`：时长 22 s × 41 fps = 902，与解码帧数一致。
- 同一会话对源视频按 `-ss 34 / -ss 230 / -ss 14 -i … -map 0:v:0` 各抽一帧（无输出即成功），再用 PIL 把 `*-0[13].png` 拼成对照图（`/tmp/pcf-craft-videos-20261205-check/`），即「起点/末点单帧 → 拼图」这条目视层。

## 边界 / 反例

- `-count_frames` 要解码全片，长视频或大批量时明显变慢；本条只在 22 s 级短片段上跑过，长片应先权衡是否只对抽样片段跑。
- 帧数自洽只证明「解出的帧数与帧率×时长对得上」，不证明每帧像素正确，也不证明内容就是想要的那一段——后者靠首尾帧对照图，前者若要更强判据需逐值/哈希比对（见 `count-only-acceptance-gates-miss-value-drift`）。
- 抽帧文件名用零填充序号（本例 `*-0[13].png`）才能让 glob 稳定选中首/末两张；改名或非零填充会让拼图取错帧而结果看起来仍然「成功」。
- 本条不覆盖批量循环的退出码语义（见 `ffmpeg-batch-remux-verify-with-ffprobe`），也不覆盖关键帧对齐导致的起点偏移。
