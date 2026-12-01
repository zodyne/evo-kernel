---
id: doom-native-comp-first-start-not-hang
type: lesson
status: candidate
scope: global
domain: emacs-doom
tags: [doom, emacs, native-comp, eln, startup, hang-diagnosis]
triggers:
  - "doom sync / 换 Emacs 版本后第一次启动，Emacs 启动慢或长时间高 CPU"
  - "ps/活动监视器看到若干 native-comp 子进程、CPU 接近 100%，怀疑 Doom 卡死/死循环（失败信号）"
  - "~/.config/emacs/.local/cache/eln/<版本-哈希>/ 下的 .eln 时间戳不断更新"
  - "采样 Emacs 启动时看到主进程外还挂着 native-comp-children（失败信号：把编译当成卡死）"
  - "想在高 CPU 期间 kill Emacs 或判定这次启动失败"
created: 2026-10-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:4b21b2ad-5038-4f1a-a479-20e9b04dc643
last_verified: 2026-10-08
superseded_by: null
schema_version: 1
related: [doom-local-per-version-artifacts]
---

# doom sync 后首次启动的 native-comp 是异步子进程：高 CPU/启动慢不是卡死

**主张**：Doom（Emacs 31 native-comp）在 `doom sync` 后的首次启动会异步编译大量包：主进程之外挂着 `native-comp` 子进程，CPU 接近打满（本机 40s 采样：`main pid=17101 cpu=99.7%`、`native-comp-children=2 cpu=102%`），同时不断向 `~/.config/emacs/.local/cache/eln/31_1-<hash>/` 写 `.eln`。这是正常编译过程，不是卡死/死循环——判据是日志里有 `Compilation finished. Compiling ...`、eln 目录时间戳持续前进，而不是「CPU 高且界面暂时没响应」。

**为什么**：native-comp 默认用子进程并行编译，父进程只负责调度；编译器在首次见到未编译的 `.el`/`.elc` 时触发，所以「刚 sync 完的第一次启动」恰好是最像挂起的时刻（CPU 满、持续写盘、启动时间远超稳态）。

**证据（本会话命令 ↔ 结果）**：
- 40s 采样脚本输出：`main pid=17101 cpu=99.7% rss=133MB | native-comp-children=2 cpu=102% rss=325MB`。
- `prof-nativecomp.txt` 含 `Compilation finished. Compiling /Users/zodyne/.config/emacs/.local/straight/build-31.1/evil-collection/modes/forge/evil-...`。
- `cache/eln/31_1-032f33bc/` 下 `.eln` 时间戳为采样当时（19:52–19:54），证明文件正在现场生成。

**边界/反例**：本条不代表「CPU 高就一定是 native-comp」；用 `native-comp-children=` 计数与「Compiling」日志区分。若 CPU 高却没有任何 native-comp 子进程/编译日志，另找原因。
