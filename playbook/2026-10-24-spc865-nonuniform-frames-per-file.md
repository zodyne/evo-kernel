---
id: spc865-nonuniform-frames-per-file
type: lesson
status: validated
scope: project:spc865
domain: radar-data-format
tags: [spc865, bin, multifile, frame-index, offsets, dataset-inventory]
triggers:
  - "给 SPC865 多文件 .bin 建全局帧索引/回放，准备用固定每文件帧数算 offsets"
  - "看到单个 SPC865 文件 80 帧，就按 80×文件数 估算总帧数（失败信号：80×78=6240，与实际 4120 对不上）"
  - "跨文件帧号映射出现跳变，或 offsets 按 0,80,160... 均匀递增"
  - "要按文件数估算 SPC865 数据集规模，发现 100M/176M/300M 等批次文件大小不同"
created: 2026-10-24
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:13f514be-6220-415e-8bff-dd363170e842
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [spc865-bin-frame-layout-verified, spc865-script-hardcoded-frame-index-overflow, natural-sort-numeric-suffix-multifile]
---

# SPC865 多文件帧数不一致：全局帧索引必须逐文件算前缀和

**主张**：SPC865 的 `.bin` 数据集里每个文件的帧数并不相同——本批 78 个文件合计 4120 帧，而单个文件就有 80 帧；80×78=6240 与实际 4120 对不上，且 4120÷78 不是整数。因此建全局帧索引/回放时，必须逐文件读取实际帧数（或按该文件字节数换算）再做前缀和，不能拿一个文件的 80 帧或平均值外推。

**为什么**：多文件采集按批次切成不同大小的文件（切片可见 `100M` / `176M` / `300M重测` / `400M重测` / `500M` 等目录，每个目录 6 个文件），固定每文件帧数会把 offsets 算错；offsets 一偏，全局帧号 g→(文件,帧) 的映射整体错位，回放/seek 会落到错误文件，而且通常不会报错。

**证据（切片命令 ↔ 结果）**
- 全量枚举：`find -L /Users/zodyne/Dev/SPC865/data -name '*.bin' | wc -l` → `78`；同一批文件的 `stat -f '%z %N'` 汇总 → `8640299200` B。
- 全量装载：`files 78 frames 4120 bytes 8640299200`。
- 单文件装载：`frames 80 data/SPS865对暗室采数_20260610/SPC865_ANSHI_NG1_2026-06-10-18-14-02_0.bin`。
- 目录分组：`78 8640299200 6 20260610/100M 6 20260610/176M 6 20260610/300M重测 6 20260610/400M重测 6 20260610/500M ...`（不同批次文件大小不同）。
- 算术反证：若 78 个文件都 80 帧，总帧数应为 6240；实际 4120，且 4120÷78≈52.8，说明各文件帧数不可能一致。

**边界 / 反例**
- 这是本会话对 `/Users/zodyne/Dev/SPC865/data` 的一次快照（78 文件 / 8.64 GB）；数据会增删，4120 只能当当时的校验锚，不能写死成常量。
- 单文件 80 帧只是其中一个文件（`..._0.bin`），不代表其余文件都更少或更多；不要据此推断分布。
- 只覆盖本会话枚举的 `.bin` 采集件；其他格式/产物未验证。
- 文件名排序是另一个坑（自然序），见 `natural-sort-numeric-suffix-multifile`；本条只约束帧数/offsets 口径。

**失败信号**
- 按 80×文件数估算总数得到 6240，而实际统计是 4120。
- offsets 呈 0,80,160,... 等差，但各文件帧数不同，跨文件帧号落在错误文件。
- 回放/seek 到某个全局帧号时，帧内容与预期批次不符，却没有越界报错。
