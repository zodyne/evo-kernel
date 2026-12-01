---
id: log-status-code-regex-matches-latency-digits
type: lesson
status: candidate
scope: global
domain: log-analysis
tags: [log-analysis, ripgrep, regex, status-code, latency, false-positive, claude-router]
triggers:
  - "从日志里数非 2xx（4xx/5xx）请求数，日志行的状态码后面还紧跟毫秒耗时（如 `auth=bearer 200 2263ms`）"
  - "过滤命令里写了 `(4[0-9]{2}|5[0-9]{2})` 这类裸三位数字模式筛状态码（失败信号：结果里混进 `auth=… 200` 的行）"
  - "统计出的『失败请求』明显偏多，或失败明细里出现状态码 200（失败信号）"
  - "用 `rg '… .* (4xx|5xx)'` 这种带 `.*` 的宽松模式在日志行内定位状态码"
  - "解析 claude-router / HTTP 访问日志并按日期×上游×状态码聚合"
created: 2026-09-27
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:a89da945-5370-4f23-8fff-a1d670730afa
last_verified: 2026-09-27
superseded_by: null
schema_version: 1
related: [pmset-log-sleep-keyword-noise-anchored-filter, awk-hhmm-threshold-matches-other-dates-inflating-progress, timestamp-anchored-log-filter-drops-raw-stderr, claude-router-per-session-routing-audit-via-log]
---

# 用裸 `(4[0-9]{2}|5[0-9]{2})` 数日志里的失败，会命中耗时字段里的数字

**主张**：日志行显式带 `状态码 + 耗时(ms)` 两个相邻数字段时（如 claude-router 的
`… → gateway auth=bearer 200 2263ms`），用无锚定的 `rg '→ gateway .* (4[0-9]{2}|5[0-9]{2})'`
筛「非 200」会把**耗时数字**（如 `4082ms` 的前三位 `408`）当状态码匹配，于是大量成功请求
被计入失败，且明细行里会出现状态码 200。修法是锚定状态码所在**字段位置**
（`auth=[a-z]+ ([1-5][0-9]{2})\b`，或先 `rg -o 'auth=[^ ]+ [0-9]{3}'` 再切字段），不要靠裸数字模式搜索。

**为什么**：`.*` 允许模式在 `→ gateway` 之后的任意位置落地，而状态码后面的耗时字段是同一行里
另一个数字串；`4[0-9]{2}` 不要求右边界，`4082ms` 的前三位就满足。更坏的是这种假阳性**有偏**：
耗时越长的成功请求越容易被 4xx/5xx 模式捞中，而「慢请求」恰恰是排查时最想看的行，混进来会被读成
「慢 = 失败」。

**证据（切片命令 ↔ 结果）**：

- 日志行格式（切片命令 4 结果）：`2026-09-23T01:50:37.840Z POST /v1/messages?beta=true
  model=deepseek-v4-flash → gateway auth=bearer 200 2263ms` —— 状态码后紧跟 `2263ms`。
- 出错命令（切片命令 12，标题「09-23 的 gateway 非 200 明细」）：
  `rg '^2026-09-23' "$L" | rg '→ gateway .* (4[0-9]{2}|5[0-9]{2})' | rg -o 'mo…'`
  结果首行：`69 model=deepseek-v4-flash → gateway auth=bearer 200   3 model=deepseek-v4-flash → g…`
  —— 一张「非 200 明细」表里第一行就是 `auth=bearer 200`，被聚合出 69 条。
  该行能被 4xx/5xx 过滤器选中，只可能是因为 `→ gateway` 之后的耗时数字里含 4xx/5xx 子串。
- 修正命令（切片命令 13，标题自述「位置锚定，不受耗时数字干扰」）：
  `rg -o '^[0-9-]{10}[^ ]* [A-Z]+ [^ ]+ model=[^ ]+ → [a-z]+ auth=[a-z]+ …'`
  输出变为按「日期 × 目标 × 状态」的干净计数：`1 2026-09-21 anthropic 404  4 2026-09-21 anthropic 401
  12 2026-09-21 anthropic …` —— 同一份日志，锚定后不再有 200 混入 4xx/5xx 桶。

**判据 / 做法**：

1. 状态码一律锚定到它的标签字段（`auth=` 后那一段，或 `HTTP/[0-9.]+" [1-5][0-9]{2}`），
   不要用「行内任意位置出现的三位数字」。
2. 退一步加右边界 `(4[0-9]{2}|5[0-9]{2})\b` 能挡住「被更长数字串包含」，但挡不住
   「另一字段本身就是合法三位数」；根治仍是字段锚定。
3. 汇报「失败 N 条」之前，至少肉眼抽 2~3 行命中行核对状态码字段。

**边界 / 反例**：

- 若日志行的状态码是**唯一**的大数字、没有耗时/字节数等其它数字字段，裸数字模式不会误伤；
  本条只针对「同一行还有别的数字字段」的场景。
- 锚点与日志格式绑定：本例是 `auth=<scheme> <status> <latency>ms`；换日志要重认字段顺序。
- 反向的坑（假阴性）不属本条：模式可能因格式变动而漏掉真失败，这是另一类问题。
