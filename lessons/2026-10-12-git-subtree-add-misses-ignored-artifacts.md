---
id: git-subtree-add-misses-ignored-artifacts
type: lesson
status: candidate
scope: global
domain: git
tags: [git, subtree, gitignore, build-artifacts, md5, repo-consolidation]
triggers:
  - "子仓库带 .gitignore 的构建产物（.so/.dylib/生成物），并入主仓后这些文件在子目录里不见了"
  - "合并后构建/测试立刻报缺库或缺二进制文件（失败信号）"
  - "把独立仓库并进 monorepo 前，要盘点哪些内容压根不在 git 历史里"
  - "tree hash 已核对一致，但工作区仍少文件"
created: 2026-10-12
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:a8d0ac1f-cecf-4353-9204-8cb68658420d
last_verified: 2026-10-12
superseded_by: null
schema_version: 1
related: [nested-repo-ignored-outer-git-status-clean, git-add-a-verify-staged-catches-gitignore-gaps]
---

# subtree 并入只搬 git 跟踪内容：被 ignore 的 .so 要从并入前备份手工拷回并 md5 校验

## 主张

把子仓库并入主仓后，不要以为 tree hash 对上了就万事大吉——被来源仓库 `.gitignore` 排除的构建产物（本例 ARM 版 `libSPX_ALG.so` / `libsqlite3.so`）不在任何 git 对象里，既不会被并入，也不在原仓库历史中。它们只能从并入前的备份目录手工拷回，并用并入前记录的 md5 核对字节一致。

## 为什么

subtree / read-tree 类操作重放的是 git 对象图，工作区只 checkout 被跟踪的文件；ignored 文件与 untracked 文件都不会随之迁移。md5 对账证明"拷回来的就是原来的字节"，比文件大小或时间戳可靠。

## 证据（会话切片命令 ↔ 结果）

- 并入前在原 `libsuc221` 目录记录：`md5 -q libSPX_ALG.so libsqlite3.so` → `e4256e8e7087ebd4282390c3470bf8a9 7bad7cebd5a9a320458939b758cbe14b`（同次 `file` 确认是 `ELF 32-bit … ARM`）。
- 并入前先把目录移走备份：`mv libsuc221 ~/Dev/libsuc221_pre_merge`，随后才做子目录并入。
- 并入后从备份拷回：`cp -p ~/Dev/libsuc221_pre_merge/libSPX_ALG.so ~/Dev/libsuc221_pre_merge/libsqlite3.so libsuc221/ && md5 -q libsuc221/libSPX_ALG.so libsuc221/libsqlite3.so` → 两个 md5 与并入前完全相同。

## 边界 / 反例

- 若产物能用构建命令重建，应记录重建方式与工具链；本例是 ARM 交叉编译产物，主机上的本地构建输出是 `.dylib`（切片里 `make` 回显 `-o libSPX_ALG.dylib`），重建不出同名 ELF，所以必须拷回。
- 拷回的文件只是工作区文件，不入 git；别人 clone 后子目录仍缺这些文件——长期要么改成构建产出，要么走制品库/LFS。
