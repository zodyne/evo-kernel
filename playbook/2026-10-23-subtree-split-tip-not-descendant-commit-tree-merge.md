---
id: subtree-split-tip-not-descendant-commit-tree-merge
type: bullet
status: validated
scope: global
domain: git
tags: [subtree, commit-tree, merge_request, 发布仓, gitlab]
triggers:
  - "把子目录推到发布仓，subtree split 的尖端与远程 main 分叉"
  - "直接推 release 被拒（失败信号：non-fast-forward）"
  - "想用 git 认证在服务器端建 MR，不想申请令牌"
  - "push 的 -o merge_request.create / target 怎么用"
created: 2026-10-23
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: capture-2026-10-23-03-03-44-341-5e1a
last_verified: 2026-10-23
superseded_by: null
schema_version: 1
related: [git-subtree-split-prefix-rewrites-shas, firmware-semantics-pin-to-tag-via-subtree-diff]
---

# subtree split 的尖端不是远程 main 的后代时：用 commit-tree 造合并提交再推 release 分支，MR 就是快进

把库代码送到 CI 发布仓：远程 main 上有只存在于远程的合并提交，subtree split 的尖端不是它的后代，直接推会分叉。做法：git commit-tree <尖端的树> -p <远程main> -p <尖端> 造一个合并提交（树取 bundle 一侧），再推成 release/<主题> 分支，MR 就是快进。用 git push -o merge_request.create -o merge_request.target=main 在服务器端建 MR，走 git 认证，不需要令牌。zsh 里 refspec 写成 "${M}:refs/heads/x"，$M:refs 会被当作 :r 修饰符。
