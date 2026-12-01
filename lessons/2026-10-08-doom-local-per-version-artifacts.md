---
id: doom-local-per-version-artifacts
type: lesson
status: candidate
scope: global
domain: emacs-doom
tags: [doom, emacs, straight, build-artifacts, version-upgrade, cleanup]
triggers:
  - "Doom 启动异常/慢，emacs --version 是 31.x 但 ~/.config/emacs/.local 下还有 build-30.x / init.30.x（失败信号：目录版本号与当前 Emacs 对不上）"
  - "升级 Emacs（brew cask emacs-app 换代 / 换二进制）后跑 doom sync，不清楚旧版本构建产物是否该留"
  - "清理 ~/.config/emacs/.local：要分辨 straight/build-<版本>、etc/@/init.<版本>.el、cache/eln/<版本-哈希> 各属于哪个 Emacs"
  - "doom sync 后怀疑还在加载旧版本字节码/eln（失败信号）"
  - "换 Emacs 大版本后第一次启动报字节码版本不匹配一类的错，想先排查残留构建产物"
created: 2026-10-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:4b21b2ad-5038-4f1a-a479-20e9b04dc643
last_verified: 2026-10-08
superseded_by: null
schema_version: 1
related: [doom-native-comp-first-start-not-hang]
---

# Doom 的 .local 构建产物按 Emacs 版本隔离：换版本后旧目录会残留，doom sync 不清、可手动删

**主张**：Doom 的本地状态按 Emacs 版本分目录存放——`straight/build-<主.次>/`、`etc/@/init.<主.次>.el`、`etc/@/init.<主.次>.d/`、`cache/eln/<主_次-哈希>/`。切换 Emacs 大/小版本（本机从 30.2 换到 brew `emacs-app` 31.1）后，旧版本目录**不会自动清除**：本机连跑 `doom sync` 与 `doom sync -b` 之后，`.local/straight/build-30.2`（33M）、`build-30.2-cache.el`（68K）、`etc/@/init.30.2.el`（928K）、`etc/@/init.30.d`（940K）仍在，而当前版本已经是 `build-31.1` / `init.31.1.el` / `init.31.d`。这些旧版本目录可安全 `rm -rf`（删掉后只剩 31.1 的对应物，Emacs 照常启动）。

**为什么**：目录名里的版本号就是 Emacs 的 `emacs-version`（如 31.1、30.2）；Doom 只对当前版本重建，不做跨版本 GC。旧目录既占空间，也让排障时无法一眼看出「哪些字节码/eln 是当前 Emacs 在用的」。

**证据（本会话命令 ↔ 结果）**：
- `doom sync` 和 `doom sync -b` 均已跑过，随后 `du -sh straight/build-30.2 straight/build-30.2-cache.el etc/@/init.30.2.el etc/@/init.30.d` → `33M / 68K / 928K / 940K`（旧版本产物确实还在）。
- `rm -rf straight/build-30.2 straight/build-30.2-cache.el etc/@/init.30.2.el etc/@/init.30.d && ls straight etc/@` → `etc/@: init.31.1.el init.31.d  straight: build-31.1 build-31.1-cache.el repos`。
- 版本来源：`emacs --version` → `GNU Emacs 31.1 Development version fac653279dcb on HEAD branch`；`brew list --versions | grep -i emacs` → `emacs-app 31.1`。
- 同一命名范式也用于 eln 缓存：`eln-load-path` 含 `~/.config/emacs/.local/cache/eln/`，本会话实际检查的目录是 `cache/eln/31_1-032f33bc/`。

**边界/反例**：本条不主张「残留产物导致了启动失败」——本会话没有把启动失败归因到旧目录的直接证据，只主张「会残留、doom sync 不清、可删」。删除时版本号必须以当前 `emacs --version` 为准，不要连带删当前版本目录。
