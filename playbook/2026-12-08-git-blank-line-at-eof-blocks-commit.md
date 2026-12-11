---
id: git-blank-line-at-eof-blocks-commit
type: lesson
status: validated
scope: global
domain: git
tags: [git, diff-check, whitespace, eof, commit, pre-commit]
triggers:
  - "git 提交/暂存后的空白检查报 new blank line at EOF，整步 exit 2"
  - "git diff --check 或 pre-commit 把提交打断，但报错只给文件:行号，不知道该删什么"
  - "文件末尾多一个空行，编辑器/生成脚本反复带回来"
  - "批量 git add 一批文件后准备 commit，想先做空白自检再提交"
created: 2026-12-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24f04-dfbb-72e5-a4dc-80e087fb0611
last_verified: 2026-12-08
superseded_by: null
schema_version: 1
related: [git-add-a-verify-staged-catches-gitignore-gaps]
---

# `new blank line at EOF` 会让整步提交 exit 2：先 `git diff --cached --check`，再删末尾空行

## 主张

把一个在文件末尾多出空行的文件加入暂存后，git 的空白检查会报
`<file>:<line>: new blank line at EOF.` 并以 **exit 2** 中止整步（`set -e` 下直接断掉后续提交）。
处理顺序应是：**先跑 `git diff --cached --check` 做空白自检**，按 `文件:行号` 删掉末尾多余空行，
再重新 stage/commit；不要把它当成 hook 故障或权限问题去排查。

## 为什么

`new blank line at EOF` 是「新增行里有文件末尾空行」，属于 `git diff --check` 家族的空白错误；
它返回非零，所以任何 `set -e` 的提交脚本都会在这里整体退出——看起来像「git add 失败」，
实际是检查器在拒绝这批内容。报错已经给了精确的 `文件:行号`，定位成本很低；
真正的成本是误判方向（去查 hook、去重试 add）。

## 证据（切片命令 ↔ 结果）

- 失败：
  `git -C "$root" add -- .gitignore projects.yaml docs/… config/rex/init.lua config/pi/ext…`（同一 `set -e` 步骤内）
  → `✗ config/rex/init.lua:184: new blank line at EOF.   Command exited with code 2`。
- 处理后同一批文件通过检查并继续后续步骤：
  `git -C "$root" add -- config/rex/init.lua docs/Prism-Workflow-Architecture.md`
  `git -C "$root" diff --cached --check`
  → 步骤继续执行到 `path: /Users/zodyne/.config/rex/init.lua exists: yes bindings: 4 …`（无空白报错）。

## 边界 / 反例

- 切片里失败命令的完整命令体被截断（只看到 `git add -- …` 的开头），因此不能逐字断定是 `git add` 本身还是同一步里的
  `git diff --check`/提交钩子报的错；能确定的是**该空白检查使整步 exit 2**，且删掉末尾空行后通过。
- 只有「新增行」会触发；已存在但未改动的末尾空行不会在这次 diff 里报。
- 不要用 `git commit --no-verify` 绕过：这会跳掉同一钩子里的其他检查；正确做法是修文件。
- 生成器/编辑器可能再次写回末尾空行，长期方案是在生成模板或格式化配置里禁止文件尾多余空行。
