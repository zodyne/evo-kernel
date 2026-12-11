---
id: remote-code-sync-by-hash-with-pre-image-backup
type: playbook
status: validated
scope: global
domain: cross-host-sync
tags: [远端同步, sha256, 备份, windows, ssh, verified]
triggers:
  - "改完本地代码要同步到远端 Windows 工作副本再跑测试"
  - "远端目录挂在共享盘/网络驱动器上，怀疑里面不是当前版本（失败信号：本地与远端 SHA256 不一致）"
  - "要证明远端跑的代码就是本地这份，而不是整目录覆盖后凭时间戳"
  - "往远端批量写入前想留一份可回滚快照"
  - "远端同步结果只有一个 updated 计数，说不清是否真的落盘一致"
created: 2026-12-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a2355d-f9b0-774c-89d3-41fd0df95fbe
last_verified: 2026-12-10
superseded_by: null
schema_version: 1
related: [replay-corpus-sha256-cross-host-case, dirty-worktree-port-baseline-must-pin-uncommitted-state]
---

# 跨机同步：逐文件 SHA256 选变更 + 写前 zip 快照 + 写后回读 verified

## 主张

把本地改动送到远端工作副本（本例 macOS → Windows `Z:\afm761-dev\viewer`）时，用**逐文件 SHA256 清单**决定传哪些文件，写入前把远端目录打 zip 快照，写完回读校验并在结果里输出 `verified`。切片里同一套流程重复了十余次，每次都是三件套齐全：`unchanged: 64 / to sync: 18`（82 个文件里只传变更）、`backup: …\.sync-backups\<时间戳>\before.zip`、`verified: true`。只信共享盘时间戳或整目录覆盖，会把「远端跑的不是本地这份」变成无法察觉的静默偏差。

## 为什么

共享盘/网络驱动器的 mtime 不可靠（时区、缓存、SMB 语义都会动它），而整目录覆盖既慢又无法在写坏时回退。SHA256 清单把「哪些文件真的不同」变成可判定事实；`before.zip` 让一次错误的批量写入可回滚；写后回读把「传过去了」升级成「远端内容与本地一致」。三者缺一，就会出现「本地测试全绿、远端跑的是旧文件」这类难以归因的失败。

## 证据（切片命令 ↔ 结果）

- 先做本地/远端哈希比对（不匹配即标 ✗）：
  `✗ --- local SHA256 --- 9195415204a1b241ec75bd34187b570d4c9e618304c6abc303d007c84bee5f5f mmwave_viewer/ui/video_panel.py a7…`
- 选变更 + 出计划：
  `Target: Z:\afm761-dev\viewer Selected files: 82 unchanged: 64 to sync: 18 UPDATE README.md ADD mmwave_viewer/playback…`
- 同步结果带快照与校验（多次同形）：
  `{"updated": 18, "verified": true, "backup": "Z:\\afm761-dev\\viewer\\.sync-backups\\20261202-144152-454959\\before.zip", …`
  后续小批：`{"updated": 2, "verified": true, "backup": "…\\20261202-144512-227627\\before.zip"`、`{"updated": 1, "verified": true, "backup": "…\\20261202-155954-925852\\before.zip"`。
- 每轮只传真正变过的少量文件（1/2/6/18），没有一次是整目录重写。

## 边界 / 反例

- 哈希必须按字节算（`shasum -a 256` / `hashlib`）；跨平台比对注意 Windows 侧十六进制是大写（先归一化再比）。
- 快照只覆盖同步目标目录；远端其它路径（如 `dist/`、`.pytest_cache/`）不在备份范围内，别把 `before.zip` 当整机回滚点。
- `verified: true` 只证明「传过去的文件与本地一致」，不证明远端能跑通；跑测要另做（本例同步后固定跑远端 pytest）。
- 首次同步/远端目录为空时 `unchanged` 会是 0，属正常，不是哈希失效。
