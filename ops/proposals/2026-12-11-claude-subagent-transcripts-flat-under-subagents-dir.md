---
id: claude-subagent-transcripts-flat-under-subagents-dir
type: lesson
status: candidate
scope: global
domain: forensics
tags: [claude-code, subagent, transcript, jsonl, corpus, rg, provenance]
triggers:
  - "在 ~/.claude/projects 里按会话取证 / 核引文，默认只搜 <cwd-slug>/<session-id>.jsonl 这一层"
  - "某个关键词在主会话 transcript 里搜不到，就准备判『这条主张在语料里没证据』（失败信号）"
  - "rg -l 的命中清单里出现 <session-id>/subagents/agent-*.jsonl，不确定它是什么、要不要算原始证据"
  - "同一项目名下 pi 树平铺 *.jsonl 零命中，但主张确实存在过"
  - "要把『谁说过 X』的结果集收敛成可信证据段清单"
created: 2026-12-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a263bc-2d61-7257-880b-a849e67b0b27
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [claude-workflow-subagent-transcript-path, locate-file-by-literal-before-window-extract, candidate-review-source-uuid-on-disk]
---

# Claude Code 的子代理记录还平铺在 `<session-id>/subagents/agent-*.jsonl`，取证必须递归到子目录

## 主张

除 `subagents/workflows/wf_*/agent-*.jsonl` 这层之外，Claude Code 还有**平铺**形态：`~/.claude/projects/<cwd-slug>/<session-id>/subagents/agent-<id>.jsonl`（中间没有 `workflows/wf_*` 层）。这些文件里保有主会话之外的原文，本次多条主张的命中所在地就是它；语料检索若只扫 `<cwd-slug>/*.jsonl`（或只扫一个 harness 的平铺会话文件），会得到空结果并把"证据只在子代理记录里"误判成"语料无证据"。举证前必须递归整棵 `~/.claude/projects`。

## 为什么

`<session-id>.jsonl` 与 `<session-id>/` 是**同级**的：主会话 transcript 是一个文件，子代理记录在与之同名的目录里。两者路径只差一层，肉眼扫目录时极易只看到平铺的 `*.jsonl`，从而把"会话目录"当成"没有更多文件"。而子代理持有的是任务级完整上下文（同一条主张可能只在子代理里出现过一次原文），漏掉它等于把可追溯的证据判成不存在。

## 证据（本会话切片，命令 ↔ 结果）

1. `rg -F -l -- '3b8c120' .pi/agent/sessions .claude/projects 2>/dev/null | grep -v '2026-12-11'` → `.claude/projects/-Users-zodyne-Dev-algommw/dc0e5594-ecb4-4ef5-a38f-5122cb6222b2/subagents/agent-aa3218bcc48cce835.jsonl`（切片截断）。
2. 先用平铺 glob 裁窗口 → 空；改用全树 `-l` 定位 → 落在子代理文件：
   - `rg -o '.{0,160}重位阵元.{0,200}' .pi/agent/sessions/--Users-zodyne-Dev-algommw--/*.jsonl | head -8` → `(no output)`
   - `rg -F -l -- '重位阵元' .pi/agent/sessions .claude/projects 2>/dev/null | grep -v '2026-12-11'` → `.claude/projects/-Users-zodyne-Dev-algommw/dc0e5594-ecb4-4ef5-a38f-5122cb6222b2/subagents/agent-aa3218bcc48cce835.jsonl`
3. `rg -c -F -- 'Output too large' .pi/agent/sessions .claude/projects 2>/dev/null | grep -v '2026-12-11' | head -20` → `.claude/projects/-Users-zodyne-Dev-suc223/515936df-dd64-4ff8-b967-d8e195ca904a/subagents/agent-a4bcc3f4902f10ef7.jsonl:1`。
4. `for a in '相干叠加' '重位' '摆格'; do rg -Fl -F -- "$a" .pi/agent/sessions .claude/projects …; done` → `##### 相干叠加 .claude/projects/-Users-zodyne-Dev-suc223/515936df-dd64-4ff8-b967-d8e195ca904a/subagents/agent-adef66d696c3a8…`（切片截断）。

三个互不相同的 `<session-id>` 目录（algommw/dc0e5594、suc223/515936df、prism/1e623c73 —— 后者见切片中 `denied by the Claude Code auto mode classifier` 的命中）都出现同一形态，不是单次偶然。

## 边界 / 反例

- 只观察到**路径形态与命中都在该文件**；没有验证这些 `agent-*.jsonl` 对应哪种 agent 类型（Task 子代理 vs workflow），也没验证它与主会话记录的对应字段。复用前先 `ls` 该目录确认形态。
- 与 `claude-workflow-subagent-transcript-path` 的 `subagents/workflows/wf_*/agent-*.jsonl` 是**不同层**，可能并存；不能把本条当成那条的替代，也不要只按其中一种路径 `ls`。
- 本次**没有**证明"同一段原文在主会话文件里一定不存在"：证据只是 pi 侧同名项目的平铺 `*.jsonl` 检索为空、而命中文件是 claude 侧子代理文件。
- `-l` 只给文件清单、不给性质：子代理文件里的命中同样可能是复核会话在转述条目，是否需要计为证据要读窗口内容再判（见 related 的 `candidate-review-source-uuid-on-disk`）。
- 子代理文件体积可达 MB 量级，别整份 `cat`/`read`；用 `rg -o` 窗口或 `sed -n` 取段。

## 失败信号（未来命中即该想起本条）

- 一份"全语料无命中"的结论，其检索范围只写了 `.../<cwd-slug>/*.jsonl`。
- 目录 `ls` 时看到 `<session-id>.jsonl` 却没注意到旁边同名的 `<session-id>/` 目录。
- 命中清单里出现 `subagents/agent-*.jsonl` 时把该文件当主会话 transcript 引用。
