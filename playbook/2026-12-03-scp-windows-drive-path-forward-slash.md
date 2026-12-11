---
id: scp-windows-drive-path-forward-slash
type: lesson
status: validated
scope: global
domain: cross-platform-transfer
tags: [scp, openssh, windows, path-form, artifact-retrieval, matlab]
triggers:
  - "要把远端 Windows（OpenSSH for Windows）上的产物/参考数据取回 macOS 本地做差分"
  - "scp 远端路径按 Windows 习惯写成 host:C:\\Users\\... 报 No such file or directory，或本地凭空多出一个叫 C: 的东西（失败信号）"
  - "基准产物落在 Windows 的 C:/Users/<user>/AppData/Local/Temp/... 下，需要按绝对路径拉回本地"
  - "要 scp -r 把远端整个 out 目录拉回来，纠结盘符后该用正斜杠还是反斜杠、要不要额外转义"
  - "取回的 .mat 与本地参考对不上，先怀疑跨平台拷贝把文件搞坏了（失败信号：没做读回校验）"
created: 2026-12-03
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a2395b-e825-73b6-b1a4-41857b4e4c06
last_verified: 2026-12-03
superseded_by: null
schema_version: 1
related: [macos-tar-copyfile-disable-appledouble, replay-corpus-sha256-cross-host-case, remote-probe-timeout-leaves-live-process]
---
# 从 Windows 取文件：scp 远端路径用 `host:C:/Users/...`（盘符后正斜杠）

## 主张

从 Windows OpenSSH 主机拉文件时，scp 的远端路径写成 `user@host:C:/Users/<user>/AppData/Local/Temp/...`
——**盘符后面跟正斜杠**，整条命令直接可用（文件和目录都行，目录配 `scp -r`）；
拉回本地后立刻用 scipy 读回与参考逐元素比对（`equal True` / `max 0.0`），把"拷贝成功"升级成"内容一致"。

## 为什么

scp 把 `host:` 之后的整串当远端路径交给对端解析：Windows 盘符里的冒号只有在 `host:path` 这个位置上才不会被误判，
所以写法必须是"主机名与冒号紧挨、盘符紧跟一个正斜杠"。反斜杠在本地 shell、scp 参数与远端 cmd 三层里都可能被当转义符吃掉。

## 证据（切片命令 ↔ 结果）

1. 单文件拉回 + 读回校验：
   `scp <win-host>:C:/Users/lycan/AppData/Local/Temp/maw_7t16r_pi_20261202_run1/out3/detect_mref.mat /tmp/maw_7t16r_3t_detect.mat && python3 -c '…'`
   → `(11, 17) (11, 17) equal True max 0.0`（两侧形状相同、逐元素相等、最大误差 0 ⇒ 拉回的文件是同一份内容）。
2. 整目录拉回：
   `mkdir /Users/zodyne/Dev/maw/maw_adk_python/reference/7t16r && scp -r <win-host>:C:/Users/lycan/AppData/Local/Temp/maw_7t16r_pi_20261202_run1/out7/ …` → `(no output)`
   ；随后 `python3 -m maw_adk_py run …` 与 `python3 -m maw_adk_py compare-run reference/7t16r …` 都在这份取回的数据上正常跑起来
   （`compare-run` 的 `exit=1` 是数值结论，不是路径/拷贝失败）。
3. 反证边界：同一会话里反斜杠写法只出现在**远端命令内部**（`ssh … 'dir C:\Users\…'`，由远端 cmd.exe 解析），
   未在 scp 的远端路径上试过 ⇒ 本条不断言"反斜杠一定失败"，只断言正斜杠形式可用。

## 边界

- 只在 OpenSSH for Windows + 免密公钥（`BatchMode=yes` 通过）的机器上验证；路径本次不含空格，含空格时远端路径需要整体加引号。
- 校验判据要用"读回 + 逐元素/哈希比对"，不要用 scp 的退出码当"数据完好"的证据（本条证据 1 就是这样判的）；跨主机同源比对可用 `replay-corpus-sha256-cross-host-case` 的 sha 思路。
- `scp -r` 从 macOS 推到 Windows 会带上 `._*` AppleDouble 伴生文件（本会话远端 `dir` 里就出现过 `._maw_anti_intf_process.p`），避免方式见 `macos-tar-copyfile-disable-appledouble`。

## 证据链接

- 会话切片：`session:01a2395b-e825-73b6-b1a4-41857b4e4c06`，命令块 5（单文件）、命令块 10、12（目录）。
