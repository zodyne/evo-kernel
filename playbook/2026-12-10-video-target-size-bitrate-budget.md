---
id: video-target-size-bitrate-budget
type: lesson
status: validated
scope: global
domain: media
tags: [ffmpeg, video, bitrate, transcode, file-size]
triggers:
  - "用户要求把视频转成『20M 左右』这类按体积交付，而不是给固定 CRF/分辨率"
  - "用 -crf 编完发现体积离目标差几倍，反复重编仍落不准（失败信号）"
  - "源视频时长已知，想先估总码率再编，避免多轮试错"
  - "高清高码率素材要压到原体积的三分之一左右，同时保留原帧率"
  - "编完只看了文件大小，没核对 container 的 duration 与平均码率（失败信号：体积对了但时长/帧率被改）"
created: 2026-12-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a259e3-1a9b-74df-9723-449d97879bc8
last_verified: 2026-12-10
superseded_by: null
schema_version: 1
related: [iphone-hevc-mov-to-mp4-stream-copy, ffmpeg-batch-remux-verify-with-ffprobe, video-clip-delivery-verify-decoded-frames]
---

# 按目标体积转码：先算 目标字节×8÷时长 的码率预算，再显式给码率

## 主张

当交付要求是「20M 左右的 mp4」而不是某个质量参数时，先由目标体积反推平均码率：`目标字节 × 8 ÷ 时长秒`（本例 20 MB、63.77 s → ≈2.51 Mbps），把结果作为 `-b:v` 的量级交给 libx264 编码；编完用 `ffprobe -show_entries format=size,duration,bit_rate` 读实际值核对，而不是用 CRF 反复试体积或只看编码器日志。

## 证据（命令 ↔ 结果）

- 源文件事实：`ls -la "/Users/zodyne/Desktop/调制波形对比.mov"` → `55285577` B。
- 编码命令（切片截断在 `-b:`）：`ffmpeg -y -i "调制波形对比.mov" -vf "scale=1920:-2:flags=lanczos" -c:v libx264 -profile:v high -pix_fmt yuv420p -b:…`，日志为 libx264 的帧内预测统计。
- 产物复核：`ffprobe -show_entries format=duration,size,bit_rate -show_entries stream=codec_name,profile,width,height,r_frame_rate…` → `duration=63.766667 size=19194858 profile=High width=1920 height=1016 r_frame_rate=60/1`。
- 由这两个硬数字可算：`19 194 858 B × 8 ÷ 63.766667 s ≈ 2.41 Mbps`；相对用户要求的 20 MB（≈2.51 Mbps）落在 96%，没有被 CRF 式的体积漂移带偏。

## 为什么

`-crf` 控制的是质量，输出体积随时长、运动量、噪声变化，想靠它命中某个 MB 数只能编完再试；码率参数直接给单位时间的比特预算，目标体积÷时长就是预算本身，能在一次编码内落到目标量级。代价是码率在简单/复杂镜头间平均分配，画质不均；需要更稳的画质分布时得上 two-pass 或 CRF+VBV（本会话未验证）。

## 边界 / 反例

- 切片里的编码命令被截断在 `-b:`，看不到实际写的码率值与是否另有 `-crf/-maxrate`；因此本条只主张「用目标体积反推码率量级并显式给码率」这一方法，不主张某个具体参数值。
- 切片里有两条几乎相同的编码命令，无法判断第二条是首条失败重试还是有意重跑；本条不主张「一次命中」，只主张最终产物的体积/时长关系。
- 码率参数是平均目标：静止画面可能明显低于目标、高动态素材可能顶到上限；要求「不低于/不高于某体积」时仍需编后按 `format=size` 判定。
- 音轨是否存在、占多少码率，切片未显示（`-c:v` 与 `format=bit_rate` 都被截断），所以「总码率」是否含音频未经证实；套用时要把音频码率从预算里扣掉再给视频码率。
- 缩放（`scale=1920:-2`）与体积达标同时发生，但本条不把降分辨率算作独立结论：没有做过「同码率不缩放」的对照。
