---
id: release-tag-invisible-in-head-log
type: lesson
status: validated
scope: global
domain: git
tags: [git-log, tag, release-baseline, decorate, source-of-truth]
triggers:
  - "整理仓库技术资料/写交付说明，要确定哪一份是『正式发布版』而不是开发 HEAD"
  - "git log -12 --oneline --decorate 整屏没有 tag，就准备下结论『这个仓库没有发布版本』（失败信号）"
  - "仓库里同时有 main 与 publish/release/* 分支，记不清 release tag 打在哪条线上"
  - "报告/清单里把开发 HEAD 的 sha 当成交付基线（失败信号：交付内容里混进未发布改动）"
  - "想一次列出所有分支与 tag 的尖端，不想逐条猜 ref 名"
created: 2026-12-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a2462a-265d-7085-8876-7d6d7c81a617
last_verified: 2026-12-05
superseded_by: null
schema_version: 1
related: [git-archive-export-branch-without-checkout, subdir-log-head-differs-from-repo-head, archive-baseline-from-head-not-worktree]
---
# 找『正式发布快照』不能靠 `git log -N`：tag 常不在 HEAD 线上，要 `--all --simplify-by-decoration`

## 主张

在一个持续开发的仓库里确定"哪一份是正式发布的资料基线"时，`git log -N --oneline --decorate` 不够用：它只沿当前 HEAD 一条历史线、且只看最近 N 条，窗口里可能一个 tag 都不出现。改用
`git log --all --simplify-by-decoration --oneline --decorate`，一次列出**所有 ref 的尖端**（tag / 各条分支），发布 tag 与开发 HEAD 才会在同一屏上显形、可区分；确定 tag 后再按 tag 取内容。

## 为什么

tag（如 `v1.1.1`）常打在 release 分支线上，与开发 `main` 分叉；或者虽在 HEAD 的祖先里，却远在 `-N` 窗口之外。此时"HEAD 最近提交里没有 tag"**不等于**"仓库没有发布版本"。而"整理已有技术资料对外交付/导入"这类任务的第一步就是把"已发布快照"与"开发中状态"分开——用错基线，交付物里就会混进未发布的改动。

## 证据（切片命令 ↔ 结果）

- 裸看 HEAD 历史：`$ git -C /Users/zodyne/Dev/pcf_bundle_v2 log -12 --oneline --decorate`
  → `9deaa1c (HEAD -> main) tools：视频改用全量帧…`、`6a62918 tools：三维显示…`、`f7cc72a tools：每个场景一张单页图…`
  —— 12 条窗口内**没有任何 tag/发布 ref**，只看这条命令会以为仓库只有 main 一条线。
- 列所有 ref 尖端：`$ git -C /Users/zodyne/Dev/pcf_bundle_v2 log --all --simplify-by-decoration --oneline --decorate -18`
  → 除 `9deaa1c (HEAD -> main)` 外，还有 `e6cd1c7 (tag: v1.1.1, publish/release/main, release/main) release:…`
  —— 发布 tag 挂在**另一个 commit** 上，与开发 HEAD 是两笔提交。
- 确认 tag 上确有交付资料：`$ git -C /Users/zodyne/Dev/pcf_bundle_v2 ls-tree -r --name-only v1.1.1 -- docs/final_report docs/algorithm_design libsuc221/include/signalProcess/pcf_po…`
  → `docs/final_report/figures/compare_0914.png`、`docs/final_report/figures/condition.png`、`docs/final_report/figures/eps_track.p…`
- 结论侧的用法：本会话末条 assistant 把「Git 发布快照 `v1.1.1`（`e6cd1c7`）」列为**正式基线**，并明确"区别于开发 HEAD `9deaa1c`"，依据是仓库 AGENTS.md 的发布/开发分流规则。
- 旁证"工作区不等于发布快照"：`$ git -C /Users/zodyne/Dev/pcf_bundle_v2 status --short --untracked-files=normal`
  → ` M README.md`、` M python/tools/run_filter_scenes.py`、`?? "data/20261020 栾枢阁/"`、`?? data/40m/`
  —— 开发线本身是脏的，更说明基线应取 tag 的树而不是工作区。

## 边界 / 反例

- `--simplify-by-decoration` 只保留"带 ref 的提交"，会**隐藏中间提交**：它适合"定位基线点"，不适合"看这段时间改了什么"。查差异要另跑 `git log --oneline <tag>..HEAD` / `git diff --stat <tag> HEAD`（本切片未做，属未验证的下一步）。
- 仓库只有一个 ref、或 tag 正好打在 HEAD 上时，两条命令等价；本条针对 release 与开发分叉（本例 `publish/release/main` / `release/main` 与 `main` 并存）的情形。
- 找到 tag 只回答"发布指向哪一笔 commit"，**不回答** tag 上的内容是否需要补最新修复；若发布流程是"tag 后继续在 main 修 bug"，仍需人工判断该用 tag 还是 tag+hotfix。
- 本条只讲"如何把发布基线显形"；按 tag 读树不碰工作区的动作与 `git archive` 见 related `git-archive-export-branch-without-checkout`。

## 失败信号（未来命中即该想起本条）

- 只跑了 `git log -N --oneline` 就说"仓库没有发布 tag / 版本号"。
- 交付清单或报告里的基线 sha 是开发 HEAD，而仓库其实有更新的 release tag。
- 面对 `main` + `publish/release/*` + `release/*` 多套 ref，靠猜分支名去找发布版，而不是用 `--all --simplify-by-decoration` 一次列全。
