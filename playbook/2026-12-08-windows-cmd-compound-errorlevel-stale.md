---
id: windows-cmd-compound-errorlevel-stale
type: lesson
status: validated
scope: global
domain: windows-remote
tags: [windows, ssh, cmd, errorlevel, exit-code, probe]
triggers:
  - "ssh 到 Windows 上用 `cmd /c \"a & b & echo EXIT=%errorlevel%\"` 一条命令串联多条探测并读退出码"
  - "远端打印过『用提供的模式无法找到文件』，紧跟的 `EXIT=%errorlevel%` 却是 0（失败信号：退出码与输出自相矛盾）"
  - "要判断 Windows 远端某个工具/文件存不存在，准备用 errorlevel 下结论"
  - "跨平台探测脚本在 Linux 上一行 `a; echo $?` 很可靠，搬到 Windows 一行 cmd 里就失灵"
created: 2026-12-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23433-b91c-7591-9f39-a6accae09a02
last_verified: 2026-12-08
superseded_by: null
schema_version: 1
related: [cmd-builtin-stdout-gbk-mojibake-not-corruption, cmd-exe-pipe-breaks-powershell-command-over-ssh]
---

# 同一行 cmd 里的 `%errorlevel%` 不可信：`where x & echo EXIT=%errorlevel%` 会打印陈旧值

## 主张

把探测和读数写在**同一条 cmd 命令行**里（`cmd /c "where rex & echo EXIT=%errorlevel%"`）时，`%errorlevel%` 在整行被解析时就已经展开完毕，反映的是这条命令**开始执行之前**的退出码，不是刚跑完那条命令的结果。判据是「退出码与输出自相矛盾」：命令已经明确打印"找不到文件"，`EXIT=` 却还是 0。要在 Windows 远端一行里拿真实退出码，用 `&&` / `||` 分流、`if errorlevel 1`、或 `cmd /v:on /c "... !errorlevel!"`（延迟展开）；否则只能退回"命令到底打印了什么"来判断。

## 为什么

cmd.exe 对整行做一次变量替换（`%NAME%`），与命令执行是两个阶段；`%errorlevel%` 只是预设的伪环境变量，所以它在 `where` 运行之前就被替换成旧值。上一行（或 ssh 会话开始前）的退出码恰好是 0 时，输出就变成「明明没找到 + EXIT=0」这种自相矛盾信号，很容易被读成「工具在，只是 PATH 有问题」或直接当成成功。

## 证据（切片命令 ↔ 结果）

- `ssh afm761-win 'cmd /c "where rex & where rex.exe & echo EXIT=%errorlevel%"'`
  → 两行 `信息: 用提供的模式无法找到文件。`（GBK 字节流，终端里显示为 `��Ϣ: ���ṩ��ģʽ�޷��ҵ��ļ���`）+ `EXIT=0`。
- 交叉验证同一事实确实为「没装」：另一条 PowerShell 探针打印
  `PATH=C:\Program Files\OpenSSH;C:\Python314\Scripts\;...`（无 rex）与 `REX_INSTALLED=False`；本机侧 `rex -S ssh://afm761-win session ls --json`
  → `Error: rex was not found on afm761-win, which looks like a Windows machine…`。三处一致 ⇒ 那个 `EXIT=0` 是假信号。
- 同批里 `net session ... & echo ADMIN_OK=%errorlevel%` → `ADMIN_OK=0` 恰好是对的（旧值为 0、真值也为 0），这类"碰巧对"的结果正是本条难被察觉的原因。

## 边界 / 反例

- 单独一次 ssh 调用只跑一条命令时，ssh 自身的退出码就是那条命令的退出码，可以照常用（本次 `where rex` 单跑、`hostname` 单跑都靠得住）。
- 只判断"输出里有没有目标串"时不受影响；受影响的是**退出码**这一路信号。
- 探针输出的中文仍是 GBK 显示层乱码（见 related），解码与否和退出码真假是两件事，别互相顶替。
