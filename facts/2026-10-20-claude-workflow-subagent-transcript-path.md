---
id: claude-workflow-subagent-transcript-path
type: fact
status: validated
scope: global
domain: claude-code
tags: [claude-code, subagent, workflow, transcript, jsonl, forensics]
triggers:
  - "主会话里只剩子代理的摘要/截断输出，要拿完整分析"
  - "审计 Claude Code workflow 子代理到底跑了什么、返回了什么"
  - "在 ~/.claude/projects/<cwd-slug>/<session-id>/ 下看到 subagents/workflows/wf_* 不知道是什么"
  - "要找 agent-*.jsonl 对应的子代理会话"
  - "tasks/*.output 只有最终结果，缺少子代理的中间记录（失败信号）"
created: 2026-10-20
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:1e62fb8a-8bae-4d15-a948-eb97045e594f
last_verified: 2026-10-20
superseded_by: null
schema_version: 1
related: [claude-session-artifacts-locate-stray-script, claude-code-bash-timeout-background-task-output-path, claude-code-workflow-subagent-internals]
---

# Claude Code workflow 子代理的记录落在 ~/.claude/projects/<cwd-slug>/<session-id>/subagents/workflows/wf_<id>/agent-<id>.jsonl

## 主张

Claude Code 的 workflow 子代理会在会话目录下留一层按子代理分开的记录：
`~/.claude/projects/<cwd-slug>/<session-id>/subagents/workflows/wf_<workflow-id>/agent-<agent-id>.jsonl`。
本次该目录里的 `agent-a00b6dbbe5631936c.jsonl` 有 2,025,580 字节。主会话 transcript 之外要审计子代理时，先到这个目录取件，同时对照 `/private/tmp/claude-501/<cwd-slug>/<session-id>/tasks/*.output`。

## 为什么

`tasks/*.output` 是任务级输出（本会话 192,298 字节，python 解析后打出了 `### mss-r5f …` 和 `## mss-r5f — risks (13) …`）；`agent-*.jsonl` 是按 agent 分开的另一层记录（本会话 2,025,580 字节）。两者粒度不同；审计子代理时只看 tasks 输出或只看主会话摘要都会缺一部分，应该两个路径都查。

## 证据（切片命令 ↔ 结果）

- `D=/Users/zodyne/.claude/projects/-Users-zodyne-Dev-afm761-dev/1e62fb8a-8bae-4d15-a948-eb97045e594f/subagents/workflows/wf_3160405f-7bd; ls -l "$D"`
  → `total 43776`
  → `-rw-------@ 1 zodyne staff 2025580 Oct 19 16:45 agent-a00b6dbbe5631936c.jsonl`
  → 同目录还有另一个 `-rw-r--r--@ 1 zodyne staff …` 文件（切片截断）。
- 路径前缀与本会话 transcript 逐段吻合：
  `~/.claude/projects/-Users-zodyne-Dev-afm761-dev/1e62fb8a-8bae-4d15-a948-eb97045e594f.jsonl`
  → 追加 `/subagents/workflows/wf_3160405f-7bd/agent-a00b6dbbe5631936c.jsonl`。
- 同级任务输出：
  `F=/private/tmp/claude-501/-Users-zodyne-Dev-afm761-dev/1e62fb8a-8bae-4d15-a948-eb97045e594f/tasks/wjbyhx2kn.output; ls -l "$F"`
  → `-rw-r--r--@ 1 zodyne wheel 192298 Oct 19 17:26 …/tasks/wjbyhx2kn.output`；
  随后 python 解析该文件，打出 `### mss-r5f …` 与 `## mss-r5f — risks (13) …`。

## 边界 / 反例

- 切片只 `ls` 了 `subagents/workflows/wf_3160405f-7bd/`，**没有**解析 `agent-a00b6dbbe5631936c.jsonl` 的内容；「文件存在且约 2 MB」是确定的，「内容完整 / 与某个子代理一一对应」未由本切片验证，使用前先抽查头尾。
- 本次只看到一个 workflow 目录和一个 agent jsonl；不同 Claude Code 版本、不同 workflow 形态可能改路径或文件名，复用前按当前版本重跑 `ls` 确认。
- 路径里的 `<cwd-slug>` 是会话启动目录把 `/` 换成 `-`；`claude-501` 前缀对应当前 uid（本机 501）。换机器/换目录要重算，不能照抄字面路径。
- 会话结束后该目录是否长期保留未验证；要留档应尽快复制出仓库/会话目录。

## 失败信号（未来命中即该想起本条）

- 主会话只剩 `### …` 摘要，想找子代理完整分析却不知道去哪取。
- 只在 `tasks/*.output` 里看最终报告，没去 `subagents/workflows/` 取 agent 级记录。
- 把 `agent-*.jsonl` 当成主会话 transcript，或把 `tasks/*.output` 当成唯一原件。
