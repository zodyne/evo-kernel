---
id: board-replay-completion-needs-manifest-and-nonzero-artifacts
type: lesson
status: validated
scope: global
domain: embedded-verification
tags: [board-replay, artifacts, manifest, verification, adc-replay]
triggers:
  - "板端回放目录里有 27KB 的 config.json，但 run.log / board_uart.bin 是 0 字节、没有 manifest.json"
  - "烧录日志出现 [STATUS] SUCCESS 就准备认定这一轮上板验证跑过了（失败信号）"
  - "要判一次 adc_replay / 板端回放是真跑完还是中途被掐断，手上只有远端目录清单"
  - "回放目录缺 manifest.json，还在找帧数从哪来（失败信号：把 config.json 当运行结果）"
created: 2026-12-01
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a230c4-69ed-71a5-b3b8-8ce44fc93286
last_verified: 2026-12-01
superseded_by: null
schema_version: 1
related: [python-log-buffered-lost-on-timeout-kill, validation-params-readable-from-artifact, count-only-acceptance-gates-miss-value-drift]
---

# 判「这轮板端回放真跑完」要 manifest.json + 非零产物；烧录 SUCCESS 和 config.json 都不算证据

## 主张（一句话）

一次板端回放完成的签名是：`manifest.json` 存在且帧数自洽（B / H / manifest_frames 相等）、`board_uart.bin` 非 0 字节、`*.run.log` 非 0 字节。反过来，**0 字节的 `run.log` + 0 字节的 `board_uart.bin` + 缺 `manifest.json`** 就是「回放没跑完」的判据——此时目录里那个 27KB 的 `config.json` 只说明参数写下去了，不说明跑过；`t1d-flash.log` 里的 `[STATUS] SUCCESS` 只说明烧录成功，与回放是否产出无关。

## 为什么

回放流程是「烧录 → 启动 appimage → 落 manifest / board_uart / 比对产物」三段，前两段成功不蕴含第三段。`config.json` 是最先落的（参数快照），`run.log` / `board_uart.bin` 由运行期写入；它们为 0 字节意味着进程在写出前就没了（被杀/崩溃/没启动）。只看 config.json 存在，等于把「配置已下发」误读成「结果已产生」，后面所有帧数/一致性结论都会建在空目录上。

## 证据（切片命令 ↔ 结果）

- 烧录成功（但仅此而已）：`… && findstr /c:"[STATUS]" t1d-flash.log` → `[STATUS] SUCCESS !!!` ×4。
- 同一轮的回放目录：`dir t1d-m1-db3 | findstr /i "manifest failure board_uart config"` → `board_uart.bin` 0 字节、`config.json` 27,428 字节；**无 manifest.json、无 failure.json**。
- 运行日志长度：`powershell -NoProfile -Command "$f="t1d-m1-db3.run.log"; (Get-Item $f).Length` → `0`。
- 完整跑完的样子（历史 T1c，作正向对照）：`t1c-l3c-m1-db3  B=20 H=20 manifest_frames=20 complete=True`（同批 db4/m1、db4/m0 同样 20/20/20）；`same_outputs.txt` → `frames 20 different 0 max_delta 0.0 PASS`；同目录存在 `board_uart.bin`、`c66_profile.txt`、`compare.*.log`。

## 边界 / 反例

- `complete=True` 只是 manifest 自报字段，仍需与 B/H/manifest_frames 三个计数对齐；三者不等即样本不齐，不能拿去判一致性。
- 0 字节 log 也可能来自输出缓冲（长任务被超时杀掉），这条的定性需要 `board_uart.bin` 与 manifest 两个独立信号同时缺失才成立。
- 反向不成立：有 manifest 也可能帧数不够（本次 T1c 门槛是 20 帧），所以「有 manifest」是必要不充分条件。
