---
id: ccm-afm761-split-bin-integrity-flags
type: lesson
status: candidate
scope: global
domain: radar-data-io
tags: [ccm, afm761, bin, split-files, capture-key, data-integrity]
triggers:
  - "接手一批 CCM/AFM761 实测 .bin 采集目录，要判断切分文件拼起来是否完整（失败信号：只看 ls 文件个数或文件大小下结论）"
  - "同一个 capture 被切成多个 .bin（如每文件 100 帧），要报『文件 N、帧 M』这类汇总"
  - "回放前怀疑数据在切分文件边界处断开或缺半帧（失败信号：直接开 GUI 肉眼找跳变）"
  - "要用 ccm.io.afm761 的 open_bin / capture_key 汇总一次采集"
  - "看到汇总里的『计数断点』或『尾部半帧』不是 0，判断是采集丢了还是拼接读错了"
created: 2026-10-29
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:344af51b-9b36-4e90-bc4c-91af54d369ed
last_verified: 2026-10-29
superseded_by: null
schema_version: 1
related: [afm761-bin-frame-header-word1-mod4, find-no-descend-symlinked-data-dir]
---

# 判断 CCM/AFM761 切分 .bin 是否完整，看 `open_bin`+`capture_key` 汇总里的「计数断点 / 尾部半帧」，不是文件数或文件大小

**主张**：一次采集会被切成多个 `.bin`（本会话每个目录 `文件 2，帧 200，每文件帧数 100`），
要判断这批切分拼成的序列是否完整，用 `ccm.io.afm761` 的 `open_bin` + `capture_key` 按采集分组汇总：
**每文件帧数是否一致、`计数断点` 是否为 0、`尾部半帧` 是否为 0B**。
文件个数、`ls -la` 的大小、`find | wc -l` 都只能说明"有几个文件"，不能说明"序列闭不闭合"。

**为什么**：`Afm761Source` 的定位就是"多个切分文件拼成一个连续序列，按内存映射随机读取"（`ccm/io/afm761.py:120` 类注释），
所以数据完整性是**拼接**这个动作的属性，而不是单个文件的属性；`计数断点`、`尾部半帧` 正是把这件事暴露成两个数字的字段。
先跑这一步再开 GUI，能把"数据本身缺帧"和"显示/算法有问题"分开，避免拿回放画面当数据体检。

**证据（会话 344af51b，命令 ↔ 结果）**
- 命令：`cd /Users/zodyne/Dev/ccm && python3 -c "import glob, os, numpy as np; from ccm.io.afm761 import open_bin, capture_key; ..."`（对采集根目录下每个子目录逐个汇总）
- 结果：
  - `角反_三个并列: 文件 2，帧 200，每文件帧数 100，计数断点 0，峰值 [7413. 7261.]，尾部半帧 0B`
  - `角反_两个横排: 文件 2，帧 200，每文件帧数 100，计数断点 0，峰值 [6519. 6331.]，尾部半帧 …`（切片在此截断）
- 同一会话里 `ls -la ~/Desktop/20261027_楼下角反采数/` 只给出目录项（`total 16`、若干 `drwx------`），
  `find . -type f -not -name '.DS_Store'` 也只列文件；两者都得不到"帧 200 / 断点 0 / 半帧 0B"这类结论。

**边界 / 反例**
- 本会话 4 个目录全部是 `计数断点 0` + `尾部半帧 0B`，**没有观察到非零样例**：这两个字段非零时该怎么解读（采集丢帧 vs 最后一个文件写了半帧 vs 跨 capture 混读），切片里没有证据，只能按字段名直读。
- `峰值` 数组的两个元素与两个切分文件数量一致，但切片没有说明它是"每文件峰值"还是"每段峰值"，不要拿它当逐文件指标用。
- 本条的入口是仓库内 Python API（`ccm.io.afm761`），不是 CLI；换仓库/换板（sr61、spc865）时对应的解析模块和字段名不同，不能套用。

**失败信号**：拿 `文件 2 / 200 帧` 当"数据完整"的判据、却没看断点与半帧；或者开完 GUI 发现回放里有跳变，才开始怀疑数据。
