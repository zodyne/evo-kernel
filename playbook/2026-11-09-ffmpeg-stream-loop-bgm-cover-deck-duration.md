---
id: ffmpeg-stream-loop-bgm-cover-deck-duration
type: playbook
status: validated
scope: global
domain: audio
tags: [ffmpeg, bgm, audio, loop, stream_loop, pptx]
triggers:
  - "背景音乐只有 1-2 分钟，幻灯片要放 5 分钟"
  - "pptx 嵌 BGM 后放到一半就没声，想靠播放器循环设置"
  - "要用 ffmpeg 把短音频拼成覆盖整场时长"
  - "生成的 wav 要作为幻灯片背景音乐并循环"
  - "不想依赖 PowerPoint 的 loop until stopped 设置"
created: 2026-11-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:38469fcc-de64-4d05-a110-c15fb04ca928
last_verified: 2026-11-07
superseded_by: null
schema_version: 1
---

# BGM 短于片子时：用 ffmpeg -stream_loop 预拼到覆盖时长再嵌入

## 主张

源曲只有 106.7s、成片约 5 分钟时，不要只嵌入这一条短音频再指望播放端循环：先用 `ffmpeg -stream_loop 2 -i art/bgm.wav …` 把它拼成 320s 的 `art/bgm_x3.mp3`，再把构建脚本里的 `bgm.mp3` 换成 `bgm_x3.mp3`。这样循环是文件本身的属性，不依赖 PowerPoint 是否开启循环。

## 证据（命令 ↔ 结果）

- 生成源曲：`time venv/bin/python music.py art/bgm.wav` → `wrote art/bgm.wav: 106.7s, peak -3.1 dBFS, rms -20.4 dBFS loop seam jump: 0.0031`。
- 预拼三遍：`ffmpeg -y -loglevel error -stream_loop 2 -i art/bgm.wav -c…` → `320.000000`，产物 `art/bgm_x3.mp3`（6 401 088 B）。
- 替换嵌入：`sed -i '' -e 's#path.join(ART, "bgm.mp3")#path.join(ART, "…'` → `3 wrote .../I_Can_Help_v5.pptx All val…`。
- 交付目录里同时出现 `I_Can_Help_背景音乐_5分钟.mp3`（6 401 088 B）和对应的 pptx；末条 assistant 也明确说 “The background music now loops for the whole slideshow”。

## 为什么

106.7 × 3 ≈ 320s，正好覆盖约 5 分钟的片子。把循环预先写进音频文件，播放端只要正常播放就能覆盖全场；否则 106.7s 后音乐结束，是否续播取决于播放器的循环设置和打开方式，交付时不可控。

## 边界 / 反例

- 3 倍是按本会话约 5 分钟的时长选的；片子更长就加 `-stream_loop` 的次数，别照抄 2。
- 源是 wav、产物是 mp3；本条没有比较不同码率或多个版本反复转码后的音质，音质敏感时保留 wav/flac 或只编码一次。
- 本会话源曲的 `loop seam jump: 0.0031`；切片没有展示接缝更大的素材拼三遍后的实际听感，别把 0.0031 当成通用阈值。
- 本机没有 PowerPoint，最终只做了格式/包结构检查，未能实际试听整段循环。
