---
id: uniflash-log-cr-only-needs-tr-before-grep
type: lesson
status: validated
scope: global
domain: embedded
tags: [uniflash, ti, 烧录, log, cr, tr, windows, ssh, grep]
triggers:
  - "要在 TI uart_uniflash.py 的烧录日志里 grep `[STATUS] SUCCESS` 或看烧到第几步（失败信号：325KB 的日志只显示出一行/两行）"
  - "cat -n / grep -c 一个 Windows 侧产生的长日志，行号停在个位数但文件几百 KB"
  - "想按日志尾部判断烧录是否跑完，tail 出来却是空的或只有 `All commands from config file are executed`"
  - "要把远端烧录日志取回本地当证据，先确认该怎么读它"
created: 2026-12-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24447-00b0-7323-acd3-99f3af7791a5
last_verified: 2026-12-05
superseded_by: null
schema_version: 1
related: [board-replay-completion-needs-manifest-and-nonzero-artifacts, windows-ssh-output-pipe-needs-lc-all-c]
---

# TI uart_uniflash 的进度日志是裸 CR 分行：不先 `tr '\r' '\n'` 就等于只有一行

## 主张

`uart_uniflash.py` 的进度输出用 `\r` 原地刷新，整份日志里**几乎没有 `\n`**。因此 `cat -n` / `grep -n` / `tail` 看到的是"一个巨型单行"，行号与真实进度步完全不对应。要在里面定位"烧到第几条命令、有没有 SUCCESS"，必须先 `tr '\r' '\n'`（跨平台取字节时再加 `LC_ALL=C`）转成行，再做 grep/sed 按行取。

## 为什么

本会话拿 `grep -c "STATUS] SUCCESS"` + `cat -n` 读这份 325,940 字节的烧录日志，只看到第 27 行是 `[STATUS] SUCCESS !!!`、28-30 是收尾三行——看上去"日志只有 30 行，SUCCESS 只有一次"。而同一个文件经 `LC_ALL=C tr '\r' '\n'` 之后，第 218、860、1005 行以后全是 `Sending …` 之类逐条下载记录。误读方向有两个：以为日志被截断（其实是被 CR 压在了一行里），或以为 SUCCESS 只出现一次就能代表整轮（真实进度条全被藏起来）。

## 证据（切片命令 ↔ 结果，逐字）

- `ls -la $L`（`L=/var/folders/…/pi-bash-9cfd094062836890.log`）→ `-rw-------@ 1 zodyne  staff  325940 Dec  5 12:03`，即 325 KB。
- `cat -n $L` → 第 `27` 行 `[STATUS] SUCCESS !!!`，`28` 空、`29` `All commands from config file are executed !!!`、`30` `Tool root: C:\Users\lycan\Desktop\repla…`——即整份 325 KB 只呈现约 30 行。
- `grep -c "STATUS] SUCCESS" $L; grep -n -B3 -A3 "STATUS] SUCCESS" $L` → 命中位置是 `27:`（同一个巨型单行内），不是一条条独立行。
- 转行后立刻能按行取：`LC_ALL=C tr '\r' '\n' < $L | LC_ALL=C sed -n '218,232p;860,875p;1005,…'` → `Sending C:/Users/lycan/Desktop/replay-r21-20261205-1141/tools/boot/sbl_prebuilt/awr2x44p-evm/sbl_qspi.release.tiimage: 6…`。
- 同一手法对第二份烧录日志成立：`LC_ALL=C tr '\r' '\n' < /tmp/flash22.log | LC_ALL=C grep -a -o "Executing command [0-9]* of [0-9]*"` → `Executing command 4 of 5` / `Executing command 5 of 5`（未转行时这些片段根本不在"行"上）。

## 边界 / 反例

- 本条只解决"怎么把日志读成行"。`[STATUS] SUCCESS` 本身**不是**跑完的判据（见 related `board-replay-completion-needs-manifest-and-nonzero-artifacts`：SUCCESS 之后仍可能缺 manifest / 产物 0 字节）。
- 别的工具日志未必这样：普通 Windows 命令是 CRLF，`tr '\r' '\n'` 只会多出空行，无害；但**不要**对已含 `\n` 的二进制/编码流做这一步。
- 若日志被 pi 的 bash 工具按 50 KB 截断，转行只能拿到被截断的那一段——先确认手上是完整文件（本例是 `/var/folders/…` 下的完整输出文件，不是回显）。
