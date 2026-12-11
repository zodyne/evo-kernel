---
id: powershell-null-object-property-empty-string
type: lesson
status: candidate
scope: global
domain: windows-remote
tags: [powershell, json, null, remote-diagnostics, evidence]
triggers:
  - "PowerShell 打印出 complete= 这类键值对时值为空，准备据此下结论『远端 run 没跑完 / 字段缺失』"
  - "Get-Content x.json | ConvertFrom-Json 赋给 $m，之后 $m.someField 全是空、还在 frames[-1] 上炸错"
  - "PowerShell 一行脚本报 无法将 Null 值表达式… / 所在位置 行:1 字符: N，看不出是哪一段坏了"
  - "要判远端 JSON 里某字段是『值为空』还是『文件不存在 / 键不存在』"
created: 2026-12-01
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a230c4-69ed-71a5-b3b8-8ce44fc93286
last_verified: 2026-12-01
superseded_by: null
schema_version: 1
related: [powershell-over-ssh-stdin-pipe, cmd-exe-pipe-breaks-powershell-command-over-ssh]
---

# PowerShell 里 `$m` 为 `$null` 时属性访问静默变空串：`complete=` 只能读成「对象是 null」，不能读成「字段为空」

## 主张（一句话）

PowerShell 对 `$null` 取属性不报错、返回 `$null`，字符串拼接后就是空串；所以 `"complete=" + $m.software_run_complete` 打出 `complete=` 时，事实是 **$m 本身是 $null（判据文件根本没读到）**，不是「该字段为空」或「run 未完成」。要区分这两种情况必须显式 `Test-Path` / 判 `$null -eq $m`，否则会把「产物不存在」误报成「产物里字段为空」。

## 为什么

`$null.Prop` 在 PowerShell 里走的是「空传播」而非抛错（严格模式之外），错误只会拖到后面第一次真正用到值的地方——本次是 `$m.frames[-1]` 才抛 `无法将 Null 值表达式…`，报错行指向 frames 而不是根因的 `$m`。诊断脚本里「空值即结论」是最容易生成假证据的地方：一个 `complete=` 空串就能让人写出「run 未完成」，而真实信息是「manifest.json 这一轮压根没生成」。

## 证据（切片命令 ↔ 结果）

- `ssh afm761-win '… powershell -NoProfile -Command "if (Test-Path manifest.json) { $m = …'`
  → `complete= ` 后紧跟 `无法将 Null 值…` + `所在位置 行:1 字符: 157`：空值被静默拼进输出，报错落在后面的索引上。
- 同一目录的实际清单（`dir t1d-m1-db3 | findstr /i "manifest failure board_uart config"`）→ 只有 `board_uart.bin 0` 与 `config.json 27,428` 两行，**没有 manifest.json**：证实 `$m` 为 null 的根因是文件不存在。
- 换解释器后拿到真实值（同一台机器、同一目录）：`C:\Python314\python.exe -X utf8 -c "…json.load…"` → `cli ['cfarRangeThreshCfg …'] pair 1 first 300 sidecar 9608f806…`，说明数据在 config.json 里，不是「为空」。

## 边界 / 反例

- `Set-StrictMode -Version Latest` 下对 `$null` 取属性会抛错，此时症状改成显式异常；本条针对默认（非严格）模式。
- 判「键存在」不能用 `$m.k` 是否为空：值为 `0` / `false` / `''` 的合法键同样输出空。要枚举 `$m.PSObject.Properties.Name`，或 `$null -ne $m -and $m.PSObject.Properties['k']`。
- 结论依赖「文件是否真的不存在」：本次另有 0 字节 `t1d-m1-db3.run.log` 与 0 字节 `board_uart.bin` 佐证该轮回放没跑完；只有 `complete=` 一个空串时不足以定性。
