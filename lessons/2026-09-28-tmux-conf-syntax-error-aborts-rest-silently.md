---
id: tmux-conf-syntax-error-aborts-rest-silently
type: lesson
status: candidate
scope: global
domain: tmux
tags: [tmux, config, 校验, 退出码, 静默失败]
triggers:
  - "写脚本用 tmux -f <conf> new-session -d 的退出码/stderr 校验 tmux 配置"
  - "tmux 配置只加载了一部分，文件后半段的设置没生效（失败信号）"
  - "改了 tmux.conf 但行为没变，怀疑配置没生效"
  - "install.sh / CI 里验证 tmux 配置能否加载"
created: 2026-09-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:a84bc6ec-4c91-4232-ad54-913dee7f7bbc
last_verified: 2026-09-28
superseded_by: null
schema_version: 1
related: []
---

# tmux 配置有语法错误时不改退出码、不写 stderr，且从错误行起静默中止后续解析

## 主张

用 `tmux -f <conf> new-session -d` 加载一份含无效行的配置时，退出码仍是 0、stderr 为空；并且错误行之后的配置**全部不再生效**（解析从中止处停下）。因此「退出码 0 + stderr 空」不能证明 tmux 配置加载成功；校验方法应在配置文件末尾放一条哨兵设置（例如 `set -g status off` 或某个 `@` 选项），启动后 `show -g` 回读确认它生效。

## 为什么

本切片对「候选判据」做了对照：

- 判据 A（`new-session` 退出码）：坏配置 `退出码=0 stderr=[]`，好配置 `退出码=0 stderr=[]` —— 无区分度。
- 哨兵判据：`early-bad`（错误行在文件前部）→ `错误行之后的设置生效=**否 → 中止了**`；`late-bad` 同样。
- 会话提交 `c2e594c fix(scripts): install.sh 的 tmux 校验形同虚设 + uninstall.sh 会把备份嵌套进去` 即由此而来。

## 边界

- 一次 `tmux -v` 加载并没有落下可见的抱怨输出（切片里该段为空），不要声称 `-v` 一定能报出错误；可靠判据是哨兵读回。
- 实测环境为 tmux 3.7b；换版本后先复核判据。
- 「错误行之后不生效」不等于「错误行之前全部生效」——切片只证明了前者。

## 证据（切片命令 ↔ 结果）

- `printf 'this-is-not-a-valid-tmux-command at all\n' > /tmp/bad.conf`；`好配置` 对照 → `坏配置: 退出码=0 stderr=[]`，`好配置: 退出码=0 stderr=[]`
- `early-bad` / `late-bad` 哨兵测试 → `错误行之后的设置生效=**否 → 中止了**`
- `tmux -f "$CF" new-session -d -x 80 -y 24` 捕获报错 → 无输出
- 提交 `c2e594c`（install.sh 的 tmux 校验形同虚设）
