---
id: bash-cwd-persists-across-claude-code-calls
type: lesson
status: candidate
scope: global
domain: agent-ops
tags: [claude-code, bash, cwd, relative-path]
triggers:
  - "Claude Code 里前一条 Bash 命令 cd 过子目录，后一条相对路径报 No such file（失败信号）"
  - "sed/cat/rg 相对路径找不到一个明明存在的文件"
  - "跨仓库/跨子目录引用文档、数据文件"
  - "要在多条 Bash 命令之间保持同一工作目录"
created: 2026-09-24
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:65149f3f-70e5-4a69-9be8-b0cfb5892785
last_verified: 2026-09-24
superseded_by: null
schema_version: 1
related: [relative-path-list-breaks-when-cd-away, backgrounded-cd-and-list-leaves-shell-cwd-unchanged, make-nothing-to-be-done-check-cwd]
---

# Claude Code 的 Bash cwd 跨调用持久：上一条的 cd 会改变下一条的相对路径基准

## 主张

Claude Code 的 Bash 工具 **cwd 跨调用持久**：上一条命令里的 `cd` 会改变后续调用解析相对路径的基准。
先 `cd` 进子目录、再在另一条命令里用相对路径引用该目录的文件可以成功；一旦中间某条命令 `cd` 去了别处，
后续相对路径就会报 `No such file or directory`。跨调用引用不在当前目录的文件，一律写绝对路径。

## 证据（本会话命令 ↔ 结果）

- `cd /Users/zodyne/Dev/wtr10/wtr10_v3.00/document && wc -l wtr10_signal_processing_v3.00.tex`（成功）→
  下一条 `rg -n ... wtr10_signal_processing_v3.00.tex` 仍用相对路径**成功**（cwd 持久在 document）。
- `cd /Users/zodyne/Dev/wtr10 && python3 ...` 之后：
  `sed -n '1500,1600p' wtr10_signal_processing_v3.00.tex` → `✗ Exit code 1  sed: wtr10_signal_processing_v3.00.tex: No such file or directory`。
- 改绝对路径 `sed -n '1495,1600p' /Users/zodyne/Dev/wtr10/wtr10_v3.00/document/wtr10_signal_processing_v3.00.tex` → 正常输出正文。

## 与相邻 cwd 坑的区别

- `backgrounded-cd-and-list-leaves-shell-cwd-unchanged`：同一条命令里 `&` 后台子 shell 的 `cd` 不作用于后续命令（**不持久**）。
- `relative-path-list-breaks-when-cd-away`：路径清单的基准随 `cd` 变化，整批失败。
- 本条：**跨工具调用**的 cwd 持久——上一条的 `cd` 影响下一条。

## 边界 / 反例

- 该行为属 Claude Code 的 Bash 工具；换执行器（如 pi 的 bash 工具）需先自测再套用。
- 写绝对路径是零成本规避；只有明确要在同一目录连续操作时才可以依赖 cwd 持久。
