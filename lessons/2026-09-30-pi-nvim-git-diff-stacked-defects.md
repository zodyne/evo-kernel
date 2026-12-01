---
id: pi-nvim-git-diff-stacked-defects
type: lesson
status: candidate
scope: global
domain: nvim-tooling
tags: [pi, git-diff, 静默失败, 叠加缺陷, nvim]
triggers:
  - "nvim 里给 pi 发送 git diff 恒定报「无改动」（功能永远返回空）"
  - "修完一处 diff 为空的原因就准备收工（失败信号：提交信息记录这是多处缺陷叠加）"
  - "调用方 cwd 与 git -C DIR 基准不一致时取 diff"
  - "一个功能「恒无输出」，排查时只盯最显眼的一处"
created: 2026-09-30
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:89d2a84a-0564-4dd9-af2a-c7f7bd71a301
last_verified: 2026-09-30
superseded_by: null
schema_version: 1
related: []
---

# pi 发送 git diff 恒报「无改动」是叠加缺陷：修一处不要断言解决

## 主张

本会话对「nvim 里 pi 发送 git diff 恒报『无改动』」的修复（提交 `0f6e663`，改 `config/nvim/lua/configs/pi.lua`，33 增 4 删）在提交信息里明确：有三个叠加的缺陷，任一个都足以让它失效；其中第一处是 `git -C DIR` 的路径基准错。

## 为什么

「恒无输出」类缺陷容易被当成单点 bug：修掉最显眼的一处后症状看起来可能没变化（仍为空），于是误判修错了方向或草草收工。本次的结构是三层都坏，逐层修才暴露下一层。

## 证据（切片命令 ↔ 结果）

- 提交命令与结果：`git add config/nvim/lua/configs/pi.lua && git commit -m "$(cat <<'EOF' fix(nvim): pi 发送 git diff 恒报「无改动」 三个叠加的缺陷，任一个都足以让它失效：1. 路径基准错。git 在 -C DIR 之 ... EOF)"` → `[knowledge-weekly-rollup-archive 0f6e663] fix(nvim): pi 发送 git diff 恒报「无改动」  1 file changed, 33 insertions(+), 4 deletions(-)`。

## 边界

- 后两处缺陷的具体内容在切片里被截断，本条不猜；要完整清单读该 commit 的 diff/提交信息。
- 证据等级是提交信息（human），没有修复前后的命令对照。
