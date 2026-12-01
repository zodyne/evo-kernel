---
id: rc127-means-command-missing-not-unreachable
type: lesson
status: candidate
scope: global
domain: shell
tags: [exit-code, 127, reachability, timeout, false-negative, health-check, macos]
triggers:
  - "用 timeout/gtimeout 或其它包装命令包住探测命令，再做可达性/健康检查"
  - "探测脚本打印 UNREACHABLE 但退出码是 127（失败信号：127 是 command not found，不是目标失败）"
  - "同一目标换 curl/ping 直测又能通（失败信号：前一个结论是假阴性）"
  - "要把外部命令的退出码直接映射成业务结论（可达/不可达、成功/失败）"
created: 2026-10-14
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:9e30478c-b500-4391-adb6-e1474c984972
last_verified: 2026-10-14
superseded_by: null
schema_version: 1
related: [macos-no-timeout-command, curl-max-time-timeout-empty-looks-like-no-match, bash-pipe-exit-code-needs-pipestatus]
---

# 探测脚本里的 rc=127 是「命令不存在」，不能当成目标不可达

**主张**：可达性/健康检查脚本不能用被包装命令的退出码直接映射「目标可达/不可达」：`timeout` 等包装器在 macOS 上不存在时整条命令 rc=127（command not found），会被脚本读成探测失败并输出 `UNREACHABLE`。做法：先 `command -v <包装器>` 判存在，或换不依赖包装器的探测（`curl --max-time N` 自带超时）。

**为什么**：rc=127 只说明 shell 没找到要执行的命令，探测根本没发生；把它当业务判据会得到「目标不可达」的假阴性，并可能触发后续错误处置（重试、走备用链路、写进报告）。退出码语义被误读与管道吞退出码（related `bash-pipe-exit-code-needs-pipestatus`）是同类误差的两个方向。

**证据（切片命令 ↔ 结果）**：

- 假阴性：`timeout 20 git ls-remote --exit-code origin >/dev/null 2>&1 && echo "REAC…"` → 输出 `UNREACHABLE (rc=127)`。
- 反证：同一目标换 `curl --max-time 5 -s -o /dev/null -w 'http_code=%{http_code}\n' "http://192.168.43…"` → `http_code=401`——服务端有应答（只是未鉴权），目标实际可达。
- rc=127 的根因（macOS 无 `timeout`）与替代方案见 related `macos-no-timeout-command`。

**边界 / 反例**：

- rc=127 也可能来自命令拼写错误、PATH 未设置、shebang 解释器缺失——都属于「命令没跑起来」，同样不应映射成目标结论。
- 要保留超时包装时，可 `TIMEOUT=$(command -v gtimeout || command -v timeout)` 后判空：为空就报「工具缺失」，而不是报「目标不可达」。
- 与 related `curl-max-time-timeout-empty-looks-like-no-match` 的区别：那条是 curl 超时（rc=28）被下游 grep 吞掉；本条是 rc=127 被当成业务判据。

**失败信号（未来命中即该想起本条）**：

- 探测输出里 `UNREACHABLE` 旁边跟着 `rc=127` 或 stderr 的 `command not found`。
- 同一目标换一种工具（curl/ping/nc）一测就通或返回 HTTP 状态码。
- 健康检查脚本在不同机器上结论不同，差异其实来自工具是否存在。
