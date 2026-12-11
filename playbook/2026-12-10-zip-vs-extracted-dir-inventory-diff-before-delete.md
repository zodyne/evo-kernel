---
id: zip-vs-extracted-dir-inventory-diff-before-delete
type: lesson
status: validated
scope: global
domain: disk
tags: [zip, unzip, inventory, dedupe, disk-cleanup, archive]
triggers:
  - "dist/ 下同时有 xxx.zip 和同名解压目录，想删一个省空间"
  - "压缩包几个 G，磁盘只剩几十 G，准备直接 rm（失败信号：没核对解压目录是否完整）"
  - "归档/搬迁前要清理重复的大文件"
  - "解压目录和压缩包文件名相同，不确定哪个是权威副本"
created: 2026-12-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a2597f-4d36-7783-858f-df13ad386c86
last_verified: 2026-12-10
superseded_by: null
schema_version: 1
related: [tar-t-listing-hides-appledouble-use-tarfile-count, grep-verify-untracked-artifact-stale-before-delete]
---

# 删 dist 里的重复压缩包前，用 unzip -Z1 与解压目录做双向文件清单差集

**主张**：`dist/` 里同时存在 `typical_datasets_20261113.zip`（du 显示 4.5G）和同名解压目录时，删 zip 前先取 `unzip -Z1` 的非目录条目、剔掉 `__MACOSX`，与 `find` 的目录清单做双向差集；本次 `zip files: 71, dir files: 71`，`in zip not dir` 与 `in dir not zip` 两段都为空，才在清理命令里 `rm -f`。只有双向差集为空，才说明解压目录是完整超集。

**为什么**：同名 + 体积"看起来配对"都不是完整性证据。只要 zip 里有目录中没有的文件（手工补充、不同批次、`__MACOSX` 之外的边角），删掉就是唯一副本丢失；而目录里多出的文件不会提示 zip 也需要保留。清单差集是最便宜、可复核的判据，且输出能直接贴进清理记录。

**边界 / 反例**：
- 清单相等只证明文件**集合**一致，不证明字节一致。本次只做了条目数/集合对比与目录级 size compare，没有逐文件校验和；若 zip 是交付物、有校验用途，或 `dist/` 被 git 跟踪，删除前需另查 `git ls-files` 与校验和。
- `unzip -Z1` 会列出目录条目与 `__MACOSX`，必须过滤后再比，否则 71 vs 71 这种"相等"可能是假象。
- 本次 `freed: 5608 MB` 是"删该 zip + 删 build 目录"同一条命令的合计，不能把 5.6G 全算到这个 zip 头上（zip 本身按 du 为 4.5G）；做体积记账时要把各删除项分开记。

**证据（切片命令 ↔ 结果）**：
- 清单对比：`cd ~/Dev/pcf_bundle_v2/dist && unzip -Z1 typical_datasets_20261113.zip | grep -v '/$' | grep -v '^__MACOSX' | sed …` → `zip files: 71, dir files: 71`、`--- in zip not dir ---`、`--- in dir not zip ---` 之后均无条目、`size compare 4.5G typical_datasets_20…`。
- 删除位置：清理命令 `rm -f pointcloud/pcf_bundle_v2/dist/typical_datasets_20261113.zip`，同一段先记 `before=$(du -sk .)`，后输出 `freed: 5608 MB`，树从 26G 降到 `20G`。
- 体量参照：`du -sh pcf_bundle_v2` → `18G`，其中 `dist` 的这个 zip 为 4.5G。
