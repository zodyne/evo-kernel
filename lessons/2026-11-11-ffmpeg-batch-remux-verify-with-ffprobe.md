---
id: ffmpeg-batch-remux-verify-with-ffprobe
type: lesson
status: candidate
scope: global
domain: media
tags: [ffmpeg, ffprobe, batch, exit-code, verification]
triggers:
  - "for 循环批量跑 ffmpeg 换封装/转码，整条命令 exit 1 但每个文件都回显了 ok"
  - "批量转码后要判断到底哪些文件失败（失败信号：整批只有一个退出码，无法定位）"
  - "准备因为循环 exit 1 就重跑整批（已有产物可能被覆盖）"
  - "交付转码产物前需要证明时长/流结构没变"
  - "ffmpeg 用 -v error 静默跑，stderr 里看不出是哪个输入出的问题"
created: 2026-11-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:1d1b4193-a338-4302-911d-6961eefd0d62
last_verified: 2026-11-11
superseded_by: null
schema_version: 1
related: [diff-in-and-chain-exit-1-masks-success]
---

# 批量 ffmpeg 的循环退出码不能判成败：逐文件回显 + ffprobe 前后时长对比才算验收

## 主张

一条 `for f in …; do ffmpeg …; done` 以 exit 1 结束时，不能据此判定转码失败或重跑：退出码只反映整条链的末端，不指向具体文件。可靠的验收是两层——循环内逐文件回显 `ok`（把「哪个文件跑完」写进输出），收尾用 `ffprobe -show_entries format=duration` 把每个产物的时长与源逐一对比。

## 证据（命令 ↔ 结果）

- 批量换封装命令（`-nostdin -v error -y -i $f.MOV -map 0:v:0 -map 0:a:0 -c copy -tag:v hvc1 -movflags …`）的结果行是 `✗ Exit code 1`，同一行里却跟着 `IMG_3992 ok`、`IMG_3989 ok`，以及两个已生成的产物（`IMG_3989.mp4` 285 641 290 B）。
- 若只看退出码，会得出「两个都失败」的结论；但产物存在且体积与源同量级（源 286 700 024 B）。
- 收尾核对命令 `for f in …; do for e in MOV mp4; do ffprobe -v error -show_entries format=duration …` → `IMG_3992.MOV 57.956667 / IMG_3992.mp4 57.963333`、`IMG_3989.MOV 200.801667 / IMG_3989.mp4 200.801667`，逐文件对齐。
- `-v error` 让 stderr 只剩错误行，切片里没有留下失败归因信息，因此本条只主张「用产物事实判成败」，不对 exit 1 的成因下结论。

## 为什么

`for` 循环把 N 次调用压成一个退出码，用户看不到「第几个文件出的问题」；而 `-y` + `-v error` 又让重跑变得危险（覆盖已正确的产物）且信息更少。把判据从「进程退出码」换成「产物事实」（文件存在 + ffprobe 时长/流与源一致），既绕开退出码语义不清，也直接对应交付要求。

## 边界 / 反例

- 时长一致只能证明容器时长对齐，不能证明码流完整（截断但时长头未更新的文件理论上仍可能通过）；本会话没有做逐帧/解码校验。
- 本会话的 exit 1 成因未知（切片里 `-v error` 没留下 stderr，命令也被截断到 `-movflags`），所以不能把这条读成「ffmpeg 批量跑总会假失败」。
- 逐文件回显要放在 ffmpeg 成功之后（本例是 `echo "$f ok"`），否则回显本身也会骗人；本条证据只显示回显存在，未显示其与 `$?` 绑定。
- 循环里若出现「第 k 个文件失败、后续继续」的情形，逐文件 ok 标记能定位，但仍需在标记里带上非零退出，否则与全局 exit 1 一样无法区分。
