---
id: move-large-data-out-same-volume-symlink
type: lesson
status: candidate
scope: global
domain: tooling
tags: [repo-slimming, mv, df, same-volume, symlink, data-directory]
triggers:
  - "仓库体积涨到 GB 级（采集数据/中间产物），要把大目录搬出仓库瘦身"
  - "准备 cp/rsync 大目录到外部存储（失败信号：没先确认源/目标是否同卷）"
  - "搬完希望测试/脚本/入口仍按原相对路径找到数据"
  - "mv 大目录耗时与体积成正比或中途被中断（失败信号：跨卷退化成拷贝）"
created: 2026-10-14
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:9e30478c-b500-4391-adb6-e1474c984972
last_verified: 2026-10-14
superseded_by: null
schema_version: 1
related: [sr61-dataset-path-is-external-symlink, hardcoded-data-dir-rot-fails-late, commit-reproducible-artifacts-verify-determinism]
---

# 大数据目录搬出仓库：先 df 确认同卷用 mv，再软链回指原路径

**主张**：把仓库里的 GB 级数据目录搬到外部存储时，先 `df -h <源> <目标>` 确认同卷——同卷 `mv` 是瞬时重命名，跨卷会退化成逐文件拷贝（慢、可中断、占双份空间）；确认同卷后再在仓库原位置 `ln -s` 回指，引用原相对路径的工具按原样访问，不必改写路径。

**为什么**：`mv` 的代价完全由「是否同卷」决定，而 `mv` 命令本身不告诉你这一点；跨卷时中断会留下「源还在、目标一半」的中间态，且大目录耗时与体积成正比。软链回指让「仓库瘦身」与「路径零改动」同时成立，比在全仓批量改写路径引用（见 related 的方向）风险低得多。代价是软链对不跟随符号链接的遍历工具可能失效（如 `os.walk` 默认 `followlinks=False`），搬完必须用真实入口复验一次读取。

**证据（切片命令 ↔ 结果）**：

- 同卷确认（命令自注 `=== 同一卷？（同卷则 mv 是瞬时重命名）===`）：`df -h . /Users/zodyne/Dev/radar-data | awk '{print $1, $NF}'` → 两行同为 `/dev/disk3s1 /System/Volumes/Data`。
- 搬运 + 回指：`mv MatlabSpc865/20260610 "$D/20260610"`、`ln -s "$D/2026…"`（`D=/Users/zodyne/Dev/radar-data/spc865`，含 1.6G 批次）。
- 结果（末条 assistant）：`SPC865/ 104 MB（重组前 ~2.0 GB）`；仓库内保留 `data/` 相对路径入口。

**边界 / 反例**：

- 目标卷是网络盘/外置盘时几乎必然跨卷，`mv` 等同拷贝——此时应先 `rsync` 完整拷贝、校验后再删源，并接受中断残留。
- 软链回指依赖消费方跟随符号链接；搬完要用真实工具（测试、`--check`、脚本）跑一次读数据验证，别只 `ls` 看链接在不在。
- 外部数据目录失去 git 保护后更容易被误删/漂移，需另立备份或校验手段（related `sr61-dataset-path-is-external-symlink` 的 CI/换机场景）。

**失败信号（未来命中即该想起本条）**：

- 搬 GB 级目录的 `mv` 跑了很久，或中途 Ctrl-C 后源与目标各留一份。
- 仓库瘦身完，工具报「数据目录不存在」，而 `ls -la` 显示原路径是一个 `->` 软链。
- 软链在仓库里，但 `find`/`os.walk` 类扫描数不到里面的文件（未 followlinks）。
