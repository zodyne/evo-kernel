---
id: ls-multi-dir-pipe-filter-loses-path
type: lesson
status: validated
scope: global
domain: shell
tags: [macos, shell, ls, pipeline, path]
triggers:
  - "用 ls dirA dirB 再接 grep/rg 找文件，准备按命中结果断定文件路径"
  - "同一份文件在多个候选目录里，想一次列出确认在哪"
  - "ls 命中了文件名，随后按猜的目录读取报 No such file or directory（失败信号）"
  - "要在 /Library 与 ~/Library 这类同名子目录之间定位资源"
created: 2026-12-01
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a2309b-07cd-760a-a354-1b6219b363ae
last_verified: 2026-12-01
superseded_by: null
schema_version: 1
related: []
---

`ls dirA dirB | rg <pattern>` 不能用来判断命中文件属于哪个目录：多目录 `ls` 的 `dir:` 标题行不含 pattern，会被过滤器整行滤掉，剩下的文件名不带任何路径前缀；要么按绝对路径逐个 `ls -la`，要么用 `find <dir> -maxdepth 1` / `rg --files <dir>` 让输出自带路径。

为什么：本会话先跑 `ls /Library/Fonts ~/Library/Fonts | rg -i "sarasa"` 拿到 `Sarasa-SuperTTC.ttc`、`SarasaMonoSCS84.ttf` 等裸文件名，据此假设它们在 `/Library/Fonts`，随后 fontTools 读取与 `ls -la /Library/Fonts/...` 连续两次报 `No such file or directory`；实际文件在 `~/Library/Fonts`（`Sarasa-SuperTTC.ttc` 843,660,112 字节、`SarasaMonoSCS84.ttf` 13,882,780 字节）。

边界：单目录 `ls` 不受影响（来源唯一）；`ls -d`/glob 展开会带路径，但这属于另一条命令形态。判断"某字体/配置到底装在哪"时，路径本身就是要验证的结论，不能靠不带路径的清单去猜——两次浪费都出在这个假设上。

证据：`ls -la /Library/Fonts/SarasaMonoSCS84.ttf ...` 回 `No such file or directory`；`ls -la ~/Library/Fonts/SarasaMonoSCS84.ttf ...` 回真实文件与大小。
