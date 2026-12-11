---
id: cp210x-com-port-vanishes-after-flash-poll-ports
type: lesson
status: validated
scope: global
domain: embedded
tags: [serial, com-port, cp210x, windows, flash, retry, pyserial]
triggers:
  - "烧录后立刻跑板端脚本，报 `SerialException: could not open port 'COM9'`（失败信号：上一轮同样的端口还能用）"
  - "serial.tools.list_ports 只剩 COM1，而 CP210x 之前明明在列表里"
  - "判定『端口名写错了 / 板子没插好 / 需要换 COM 口』之前"
  - "无人值守脚本要连续做 烧录 → 上板跑 → 取结果，需要一条等端口回来的判据"
created: 2026-12-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24447-00b0-7323-acd3-99f3af7791a5
last_verified: 2026-12-05
superseded_by: null
schema_version: 1
related: [cli-split-list-ports-column-contract, remote-probe-timeout-leaves-live-process]
---

# 烧录后 CP210x 的 COM 口会从枚举列表消失再回来：轮询 `list_ports` 后重试，别改名换口

## 主张

Windows 烧录机上 `COM9 = Silicon Labs CP210x USB to UART Bridge` 在烧录/复位后会**短暂从设备枚举里掉出去**。此时脚本报 `SerialException: could not open port 'COM9'`，而同一时刻 `serial.tools.list_ports.comports()` 里只剩 `COM1`。这不是端口名写错、也不是板子掉了：等几秒后 CP210x 会自己回到列表（同名 COM9），原命令原样重跑即 `exit=0`。所以正确动作是"轮询 `list_ports` 直到 CP210x 出现 → 重试原命令"，而不是改端口号、换线、改脚本。

## 为什么

COM 号由 USB 枚举分配，烧录走的是同一条 CP210x 的 UART；烧录器关闭端口、板上电复位这一小段时间里，pyserial 打开端口会失败，而设备节点的重枚举还没回来。把它当"端口名错"处理会引出更糟的返工：试 COM1..COMn、改代码里的 `--port`、甚至怀疑板子烧坏了——而实际上只差一次 sleep + 重试。判据要落在"设备出现了没有"（`list_ports` / `Get-PnpDevice`），不是"这一次 open 成不成功"。

## 证据（切片命令 ↔ 结果，逐字）

- 正常状态：`ssh afm761-win "C:\Python314\python.exe -c \"import serial.tools.list_ports as l;[print(p.device,p.description) for p in l.comports()]\""` → `COM9 Silicon Labs CP210x USB to UART Bridge (COM9) COM1 ͨ�Ŷ˿� (COM1)`。
- 失败：烧录后 `sleep 6; … python -X utf8 -m adc_replay …` → `↳ exit=1 Traceback (most recent call last): … raise SerialException("could not open port {!r}: {!r}".format(self.portstr…`。
- 掉出枚举：同一时刻打印 `p.device|p.description|p.hwid` → `↳ COM1 | ͨ�Ŷ˿� (COM1) | ACPI\PNP0501\1`（只有 COM1，CP210x 不见了）。旁证：`powershell -NoProfile -Command "Get-PnpDevice -PresentOnly | Where-Object { $_.Class -eq 'Ports' … }"` 也只剩端口类设备的表头/COM1。
- 自己回来：再打印一次 comports → `↳ COM9 | Silicon Labs CP210x USB to UART Bridge (COM9) COM1 | ͨ…`。
- 原样重试成功：`sleep 8; … 同一条 python -m adc_replay …` → `↳ exit=0`。

## 边界 / 反例

- 本条不主张"所有串口失败都该重试"：同一会话里还有一次成功开出端口但 `Write timeout`（`failure.json: "error": "SerialTimeoutException: Write timeout"`），那是另一层问题，重试前应先确认板子在 QSPI 启动而不是 UART boot（见 r20 HANDOFF 的原话：`发命令前确认板子在 QSPI 启动，不是 UART boot`）。
- 等待时间不是常量：本例掉线窗口落在 ~6–8 s 的 sleep 之间；脚本要写成"轮询 + 上限"，写死一个 sleep 会在慢机上复现同样的 failure。
- `Get-PnpDevice` 在中文 Windows 上输出列宽会乱，判据用 `list_ports` 里有没有 `CP210x` 这串 ASCII，不要 grep 中文描述。
- 若长时间（远超数十秒）都不回来，才该按真断连处理：查 USB、查供电、查是不是另一进程占着端口。
