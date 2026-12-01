---
id: macos-bsd-head-zero-line-count
type: lesson
status: candidate
scope: global
domain: macos-shell
tags: [macos, bsd, head, shell, portability, error-handling]
triggers:
  - "macOS 上写 shell 循环，把按变量算出的行数传给 head -N"
  - "命令输出里反复出现 `head: illegal line count -- 0`（失败信号：循环里每个分支都拿不到预期内容）"
  - "从 Linux 脚本搬 `head -0` / 可能为零的计数到 macOS 自带工具链"
  - "循环里对多个 key 打印『key -> 值』，结果每个分支只回一行 head 报错"
created: 2026-10-22
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:eed74955-c32e-404b-b2cd-4374dd3fdc45
last_verified: 2026-10-22
superseded_by: null
schema_version: 1
related: [macos-bsd-cat-no-dash-a, macos-bsd-sed-inplace-needs-suffix, macos-bsd-ls-time-style-silent-empty]
---

**主张**：macOS 自带的 BSD `head` 不接受行数 0。把可能为 0 的计数直接拼进 `head`（如 `head -0`）会报 `head: illegal line count -- 0`，且不产生任何数据；在循环里会对每个分支各报一次，最终输出全是错误行。

**为什么**：本会话按扩展名（txt/md/json/log/csv）循环读取 LaunchServices 映射，传给 `head` 的行数为 0，结果 5 个分支全部返回 `head: illegal line count -- 0`，没有一行映射数据。命令失败后的空输出很容易被误读成"没有对应关联"。切片里的下一条命令改为 `defaults read ... | sed -n '1,200p'` 直接读全量 plist，才拿到 LSHandlers 内容。

**怎么做**：
1. 传给 `head` 的行数先夹到下限 1：`n=$(( n < 1 ? 1 : n ))`，或者 `[ "$n" -gt 0 ] && ... | head -n "$n"`。
2. 只是想"有就取前 N 行、没有就空输出"时，不要依赖 `head` 处理 0 行；在调用前显式判 0 并跳过。
3. 看到 `illegal line count` 后，不要把同一管道的空 stdout 当作"零命中/无数据"的证据，先修参数再重跑。

**证据（切片原文）**：
- 命令：`for ext in txt md json log csv; do printf "%-6s -> " "$ext"; defaults read com.apple.LaunchServices/com.apple.launchservices.secure LSHandlers 2>/dev/…`
- 结果：`txt    -> head: illegal line count -- 0 head: illegal line count -- 0 md     -> head: illegal line count -- 0 …`（每个扩展名都重复）
- 下一条命令：`defaults read com.apple.LaunchServices/com.apple.launchservices.secure 2>/dev/null | sed -n '1,200p'` → 正常输出 `{ LSHandlers = ( … ) }`

**边界**：切片里该循环命令的原文被截断在 `2>/dev/`，看不到完整的管道和计数来源，因此只能确认"传给 head 的计数是 0"，不能确认变量为何算成 0。本条只覆盖 macOS 自带 `head` 的实测行为；未测试安装 GNU coreutils 后 `ghead` 的表现。
