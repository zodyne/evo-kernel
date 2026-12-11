---
id: system-disk-14g-free-before-ml-install
type: fact
status: validated
scope: global
domain: dev-environment
tags: [disk-space, df, macos, pytorch, dataset, install]
triggers:
  - "要在本机装 PyTorch / nuscenes-devkit / 大 wheel 或下载数据集，先判断系统盘装不装得下"
  - "df -h 显示系统盘 97% 占用、可用只剩十几 Gi，方案里仍要落多 GB 的依赖或数据（失败信号）"
  - "pip/uv 装到一半报 ENOSPC 或留下半装的 site-packages，怀疑是包不兼容（失败信号：其实是盘满）"
  - "给本机规划『本地训练/本地跑仿真』，但没核算写盘体积"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23f58-37b6-75d3-88b8-939009982773
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [env-survey-compound-command-timeout-loses-all-facts, pyinstaller-freeze-venv-system-site-offline]
---

# 本机系统盘 460Gi 已用 425Gi、仅剩 14Gi（97%）：多 GB 的本地环境要先核算余量再动手

**主张**：这台 Mac 的系统盘 `/dev/disk3s1` 是 460Gi、已用 425Gi、**可用 14Gi、容量 97%**（两次 `df -h` 之间结果一致）。任何要在本机下载/解包/落盘多 GB 内容的计划——torch/torchvision 这类大 wheel、nuscenes-devkit 及其数据、构建产物——都应先按 14Gi 这个上限核算，再决定是清理、外置还是改离线/小样本路线。

**为什么**：安装器解包时的临时占用常常大于最终体积，14Gi 的余量很容易在「先下 wheel 再解包」阶段被吃掉；磁盘满的典型表现是解包中途 `ENOSPC`、site-packages 留下半装的文件，之后 `import` 报错，看起来像版本不兼容而不是空间不足——这类误判比直接报「空间不够」贵得多。

**边界 / 反例**：

- 这是 2026-12-09 的**快照**，清理或换机后就失效；引用前重跑 `df -h`。
- 同一次勘察还记到内存 24GB（`hw.memsize` 25769803776）与 Apple M3：那是「不要规划本地大训练」的量级参考，与安装期写盘是两件事，别混成一条结论。
- 本条不证明本会话因此改过方案（方案里未出现安装动作）；它只是把「先核算体积」的前提事实固定下来。

**证据**（session 01a23f58 切片，命令 ↔ 结果）：

- `printf '%s\n' '--- 学习机算力与空间 ---'; uname -sm; sw_vers -productVersion; sysctl -n machdep.cpu.brand_string hw.memsize; df -h .` ↳ `Darwin arm64 15.7.8 Apple M3 25769803776 Filesystem Size Used Avail Capacity …`
- `df -h .; uv --version` ↳ `Filesystem Size Used Avail Capacity … Mounted on /dev/disk3s1 460Gi 425Gi 14Gi 97%`
