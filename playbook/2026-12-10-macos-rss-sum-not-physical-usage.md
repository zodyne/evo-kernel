---
id: macos-rss-sum-not-physical-usage
type: lesson
status: validated
scope: global
domain: macos
tags: [macos, memory, rss, ps, top, vm_stat, measurement]
triggers:
  - "回答『这台机内存用了多少 / 还剩多少』，手上只有 `ps -Axo rss` 的求和结果"
  - "把各进程 RSS 加起来后准备与 `sysctl hw.memsize` 相减算剩余内存（失败信号：两个数对不上，差了好几 GiB）"
  - "在 macOS 上做内存体检，要同时给『谁在吃内存』的排名和『整体水位』的结论"
  - "RSS 合计与 top / 活动监视器显示的『已用内存』不一致，想判断哪个数字能当结论"
  - "长 uptime（数周不重启）的 Mac 上评估内存是否吃满，只采到进程级数据"
created: 2026-12-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a259e9-d0bd-7204-a053-fdb0f986d919
last_verified: 2026-12-10
superseded_by: null
schema_version: 1
related: [cache-estimate-vs-measured-rss-tolerance, frameview-ring-budget-by-capacity-not-measured, top-mem-ranking-empty-stderr-suppressed]
---

# 进程 RSS 求和不是物理内存占用：本机加出 18.42 GiB，top 报的是 23 GiB 已用

## 主张

macOS 上判断"内存是否吃满"，口水位结论只能取系统口径（`top` 的 PhysMem 已用、`vm_stat` 分页分类、`vm.swapusage` 的 used），**不能**用 `ps -Axo rss` 求和代替，也不能拿它与 `hw.memsize` 相减推"还剩多少"。本机实测：前 200 名进程 RSS 合计 15.14 GiB，全部进程 RSS 合计 18.42 GiB，而物理内存 24 GiB（`hw.memsize = 25,769,803,776 B`）、top 报的物理已用是 23 GiB、swap 已用 1780.38M / 3072M 上限。三个数各自成立，但跨口径相减没有意义。

## 为什么

两个方向都会错，而且错得不对齐：

- **虚高**：共享页（框架、dyld 共享缓存、系统无头进程的公共映射）在每个进程的 RSS 里各计一次，求和会重复计入——切片里这条命令的输出自带口径标注"（含共享内存重复计数）"。
- **虚低**：被压缩进 compressor 的页、wired 内核内存、页缓存等不作为任何进程的 RSS 出现；本机 18.42 GiB 的 RSS 合计明显低于 23 GiB 物理已用，差额就来自这些不落在进程上的部分。

所以"RSS 合计 18.42 + 剩余 = 24"这类算式会得出与实际（swap 已在用、物理已用 23/24 GiB）完全相反的宽松结论。进程排名（谁大谁小）仍然可用，总量结论必须换口径。

## 边界 / 反例

- 本条只说"不能代替/不能相减"，没说 RSS 不能用于**相对**排序：同一次采样里按 RSS 排 top-N 找内存大户仍然有效。
- 想拿单进程的"真实占用"要看 footprint 而不是 RSS（`top -pid <pid> -l 1 -stats pid,command,mem`，本机 VM 进程 `42161 com.apple.Virtua…` 显示 8220M）；两者差异有多大本条没逐进程对拍，别引申成具体倍数。
- 切片结果被截断，`ps`/`top` 明细行只见首行，swap 上限（3072M）与磁盘余量的关系未取得可比数据，故本条不涉及"swap 上限由磁盘余量决定"。
- 换页计数器（`memory_pressure` 的 Swapins/Swapouts 各 30 万量级）是否可当"当前压力"，本会话无对照观测，不做结论。

## 证据（session 01a259e9 切片，命令 ↔ 结果，逐字）

- 物理规格：`sysctl -n hw.memsize | awk '…'` ↳ `25769803776 bytes = 24.00 GiB`；`sw_vers` ↳ `ProductName: macOS / ProductVersion: 15.7.8`。
- RSS 求和：`ps -Axo rss= | sort -rn | head -200 | awk '…'` ↳ `top200 RSS 合计: 15.14 GiB`；同命令全量合计 ↳ `18.42 GiB  (物理共享页被重复计入，仅参考)`。
- 系统口径：末条 assistant 汇总表 ↳ `物理已用 | 23 GiB`（引 top 的 `23G us…`）；swap ↳ `vm.swapusage: total = 3072.00M  used = 1780.38M`。
- 规模与时长（解释为何累计量不可直读）：`uptime` ↳ `16:27  up 21 days,  7:54, 14 users, load averages: 1.64 2.12 2.31`；进程数 ↳ `总进程: 802`。
