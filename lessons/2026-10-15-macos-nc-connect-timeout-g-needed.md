---
id: macos-nc-connect-timeout-g-needed
type: lesson
status: candidate
scope: global
domain: macos-networking
tags: [nc, macos, tcp-probe, connect-timeout, blackhole, boundif, pkill]
triggers:
  - "macOS 上用 nc -z -w N 探端口，目标不回 RST（防火墙 DROP / 黑洞），命令长时间不返回、被工具 120s 超时转后台（失败信号）"
  - "探测进程残留：命令转后台后要 pkill -f 'nc ...' 才收得掉"
  - "-b en5 绑定有线口做多网卡路径探测，循环里每个黑洞端口都可能挂住整条命令"
  - "要区分端口的 DROP（超时）与 CLOSED（RST 立即回落）"
created: 2026-10-15
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:4d95abb5-1349-4da4-be12-31808ce7a06e
last_verified: 2026-10-15
superseded_by: null
schema_version: 1
related: [lan-port-probe-explicit-list-not-full-range, macos-lan-live-host-discovery-ping-sweep-arp, macos-onlink-intranet-needs-secondary-ip-not-route]
---

# 黑洞目标上的 macOS `nc` 探测要显式给 `-G`（连接超时），只写 `-w` 会把整条命令挂到超时

**主张**：对不回包（被 DROP）的目标做 TCP 探测时，macOS/BSD `nc` 的 `-w` 不足以结束「连接建立」阶段：本会话 `nc -b en5 -z -v -w 3 <lan-ip> {22,80,443}` 跑了 120s 仍未返回、被工具转后台，从落盘输出只看到 `nc: connectx ... failed: Operation...`；把探测改成 `nc -b en5 -G 2 -z -w 2` 后，同一目标（同样绑 en5）的批量探测与四组对照探测都在同一命令内正常返回。要限住连接尝试就用 **`-G <秒>`**。

**为什么**：`man nc` 里 `-G conntimeout` 是「TCP connection timeout in seconds」，而 `-w timeout` 是「连接与 stdin 空闲超过 timeout 秒后静默关闭」——管的是连上之后，不是 SYN 发出到连上这段。黑洞目标 SYN 无响应时，没有 `-G` 只能等内核 TCP 重传超时（分钟级），命令级 120s 超时先到。

**证据（会话 4d95abb5 命令 ↔ 结果）**：
- 挂死：`for p in 22 80 443; do ... nc -b en5 -z -v -w 3 <lan-ip> $p 2>&1 || true; done` → `Command did not complete within its 120s timeout and was moved to the background (ID: bt0jp7jby)`；随后从该命令的输出文件读到 `--- port 22 --- nc: connectx to <lan-ip> port 22 (tcp) failed: Operation`（连接阶段没结束）。
- 收尸：`pkill -f "nc -b en5"` → `killed stale nc probes` / `(no nc probes left)`——转后台的 nc 不会自己退出。
- 对照组（补 `-G`）：`for ip in 77 106 121 128 132 188; do ... nc -b en5 -G 2 -z -w 2 <ip> 22 ...; done` → 正常返回；`for hp in "<lan-ip> 80" "<lan-ip> 53" "<lan-ip> 22" "<lan-ip> 22"; do ... nc -b en5 -G 2 -z -w 2 ...; done` → 四行结果（`-> closed` 等）在同一命令内返回。
- 选项来源：探测前后跑过 `nc -h` 查本机选项，用法行里 `-w timeout` 与（man）`-G conntimeout` 是两个不同超时。

**边界 / 反例**：
- 本会话只在单个黑洞目标上实测过挂死；可达目标上带不带 `-G` 都能返回。结论按「黑洞 / 丢包目标」理解，不要外推成「所有 nc 都必须 `-G`」。
- 这条只管「探测命令别挂死」；`-G 2` 返回的结果含义（closed / 超时）另行解读，别把「命令返回了」当成「端口探测结论可信」。
- 外层 `timeout` 在这台 macOS 上不可用（本会话里 `timeout 20 traceroute ...` → `command not found: timeout`），所以参数层面的 `-G` 是主要防线。
- 已有条目 `lan-port-probe-explicit-list-not-full-range` 已用 `nc -z -G 1` 的显式端口列表探法；本条补的是「省掉 `-G` 的代价」。

**失败信号（未来命中即该想起本条）**：`nc -z -w 3` 这类探测长时间零输出、整条命令被工具转后台；或给多网卡探测循环加超时却只想到 `-w`。
