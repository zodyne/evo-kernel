---
id: cmd-builtin-stdout-gbk-mojibake-not-corruption
type: lesson
status: validated
scope: global
domain: windows-remote
tags: [ssh, windows, cmd-exe, codepage, mojibake, dir, tasklist]
triggers:
  - "ssh 到中文 Windows 跑 dir / tasklist，输出是 `������ C �еľ�û�б�ǩ` 这类乱码（失败信号）"
  - "远端目录列表读不出来，准备下『scp 复制失败 / 路径含中文不可用 / 文件被搞坏』的结论"
  - "要靠 dir / tasklist 的文本判断远端产物是否存在、MATLAB 进程是否还在"
  - "经 SSH 拿到 Windows 内建命令输出，要分清乱码是显示层还是数据层"
  - "远端 Windows 返回的文本想直接 grep 关键字来自动判定成功与否"
created: 2026-12-03
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a2395b-e825-73b6-b1a4-41857b4e4c06
last_verified: 2026-12-03
superseded_by: null
schema_version: 1
related: [windows-powershell-getcontent-utf8-mojibake, cmd-exe-pipe-breaks-powershell-command-over-ssh, gbk-source-conversion-verify-replacement-chars]
---
# `dir`/`tasklist` 经 ssh 的乱码是控制台码页显示问题，不是数据损坏

## 主张

在中文 Windows 上通过 ssh 跑 cmd.exe 内建命令（`dir`、`tasklist` 等），stdout 里的中文会变成
`������ C �еľ�û�б�ǩ` / `ӳ������ PID �Ự��` 这种替换符串；这只发生在**文本显示层**，
不表示远端文件损坏、路径不可用或 scp 拷坏 —— 判据要落在"退出码 + 把文件取回本地读回校验"上，
不要 grep `dir`/`tasklist` 的输出做自动判断。

## 为什么

cmd.exe 内建命令按控制台代码页输出（中文 Windows 默认 936/GBK），ssh 会话把这些字节原样透传，
本地 UTF-8 终端逐字节按 UTF-8 解码，GBK 双字节就碎成 `�`。文件内容与文件系统不经过这层编码转换，
所以同一台机上被 scp 取回的数据依然逐字节正确（下面证据 4）。

## 证据（切片命令 ↔ 结果）

1. `ssh -o BatchMode=yes <win-host> 'dir C:\Users\lycan\AppData\Local\Temp\maw_adk_pi_20261202165010'`
   → 首行 `������ C �еľ�û�б�ǩ`，目录行 `C:\…\maw_adk_pi_20261202165010 ��Ŀ¼`（中文全成替换符，路径本身 ASCII 完好）。
2. `ssh <win-host> 'tasklist /FI "IMAGENAME eq MATLAB.exe"'`
   → 表头 `ӳ������ PID �Ự�� …`（同一个码页问题，命令本身正常返回）。
3. `ssh <win-host> 'dir …\out7'` → 同样乱码；紧接着该目录 `scp -r` 成功（`(no output)`），
   本地 `python3 -m maw_adk_py run …` 在取回的数据上跑通 ⇒ 乱码没有影响可取性。
4. 数据层独立的硬校验：`scp <win-host>:C:/…/out3/detect_mref.mat /tmp/… && python3 -c '…scipy.io…'`
   → `(11, 17) (11, 17) equal True max 0.0`（同一台机的产物逐元素相等）。

## 边界

- 本条只讲**内建命令 stdout 的显示层**；读 Windows 上 UTF-8 文件内容得到「涓婄綉」是另一条路径的问题，见 `windows-powershell-getcontent-utf8-mojibake`。
- 要确认远端文件存在/一致，用可机器判定的方式：远端 `Get-FileHash`/`certutil -hashfile` 取哈希，或直接取回本地比对（证据 4），别解析中文列目录文本。
- 想消掉乱码可以 `chcp 65001` 或落 `.ps1`（见 `cmd-exe-pipe-breaks-powershell-command-over-ssh`），但本条的主结论是"乱码不妨碍判定，别据此返工"。

## 证据链接

- 会话切片：`session:01a2395b-e825-73b6-b1a4-41857b4e4c06`，命令块 3 / 6 / 9 / 5。
