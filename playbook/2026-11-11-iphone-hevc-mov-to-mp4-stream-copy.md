---
id: iphone-hevc-mov-to-mp4-stream-copy
type: playbook
status: validated
scope: global
domain: media
tags: [ffmpeg, hevc, hvc1, mp4, remux, iphone]
triggers:
  - "iPhone 录的 HEVC .MOV 要转成 .mp4 交付/播放"
  - "转 MP4 时不想重新编码，要求画质和文件大小基本不变"
  - "ffprobe 显示 MOV 里除了 hevc/aac 还有 unknown,data 流，担心 MP4 封装出问题（失败信号：data 流被带进 MP4）"
  - "苹果设备/QuickTime 打不开转出来的 HEVC MP4，怀疑缺 hvc1 标签"
  - "转完要核对时长（失败信号：mp4 时长与源差出秒级）"
created: 2026-11-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:1d1b4193-a338-4302-911d-6961eefd0d62
last_verified: 2026-11-11
superseded_by: null
schema_version: 1
---

# iPhone HEVC .MOV → MP4：`-map 0:v:0 -map 0:a:0 -c copy -tag:v hvc1` 直接换封装

## 主张

iPhone 拍的 .MOV 转 MP4 不需要重编码：用
`ffmpeg -nostdin -v error -y -i <f>.MOV -map 0:v:0 -map 0:a:0 -c copy -tag:v hvc1 -movflags … <f>.mp4`
把 HEVC 视频流与 AAC 音频流原样搬进 MP4 容器，显式只保留首条视频+首条音频（丢掉 MOV 里额外的 `unknown,data` 流），并给 HEVC 轨道打 `hvc1` 标签。产物体积与源几乎相同、时长一致，画质无损。

## 证据（命令 ↔ 结果）

- 源探测：`ffprobe -v error -show_entries stream=codec_type,codec_name,width,height -of csv=p=0 $f.MOV` → 两个文件都是 `hevc,video,1920,1080` + `aac,audio` + 3× `unknown,data`；源体积 `IMG_3992.MOV` 73 250 051 B、`IMG_3989.MOV` 286 700 024 B。
- 换封装：`for f in IMG_3992 IMG_3989; do ffmpeg -nostdin -v error -y -i $f.MOV -map 0:v:0 -map 0:a:0 -c copy -tag:v hvc1 -movflags …; done` → 逐文件回显 `IMG_3992 ok`、`IMG_3989 ok`，目录里出现 `IMG_3989.mp4` 285 641 290 B（源 286 700 024 B，差约 1 MB，量级等于被丢掉的 data 流/容器开销）。
- 时长核对：`ffprobe -v error -show_entries format=duration -of …` → `IMG_3992.MOV 57.956667` / `IMG_3992.mp4 57.963333`；`IMG_3989.MOV 200.801667` / `IMG_3989.mp4 200.801667`。
- 末条 assistant：交付 `IMG_3992.mp4`（约 70 MB，58 s）与 `IMG_3989.mp4`（约 272 MB，3 分 21 秒），明确说明「只是换封装，没有重新编码」。

## 为什么

- `-c copy` 让视频/音频码流零转码，所以画质不变、体积近似、耗时与体积无关（本会话两个文件 73 MB / 286 MB 均在一条循环里完成）。
- `-map 0:v:0 -map 0:a:0` 是必要的收窄：源 MOV 带 3 条 `unknown,data` 流，全量拷贝会把不相干的数据轨一并塞进 MP4。
- `-tag:v hvc1`：会话里给出的理由是 MP4 中的 HEVC 需要 `hvc1` 标签，苹果设备/QuickTime 才能正常识别该轨道。
- 7 ms 的时长差（57.956667 → 57.963333）出现在 58 s 的短片上、而 200 s 的片子完全一致，属于容器时间基取整量级，不是丢帧。

## 边界 / 反例

- 切片里的命令被截断，`-movflags` 的具体取值未落在证据里（只有 `-movflags` 这个前缀），别把 `+faststart` 之类当成已执行的事实。
- 「不加 `-tag:v hvc1` 苹果端就打不开」这一条来自会话叙述，切片没有对照实验；本条的硬证据是「加了之后产物时长/体积正常」。
- 全程没做播放验证，只有 `ffprobe` 的流与时长核对；也不能据此断言 HDR/杜比视界、慢动作（高帧率）或含多条音轨的素材同样适用。
- 丢 `unknown,data` 流是有意为之：若该 data 流承载元数据（如时间码）而下游需要它，这个配方就会丢信息，改用 `-map 0` 并逐个确认。
