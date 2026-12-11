---
id: tar-t-listing-hides-appledouble-use-tarfile-count
type: lesson
status: validated
scope: global
domain: macos
tags: [macos, tar, appledouble, verification, windows, false-negative]
triggers:
  - "macOS 上打完 tar 用 `tar -tf | grep '\\._'` 复查，返回 0 就准备发货"
  - "Windows 解包后顶层冒出 ._tools / ._include 这类伴生文件"
  - "只删掉顶层 ._* 之后仍有 ._ 文件被 import 或遍历扫到（失败信号：`dir /s /b ._*` 还列出子目录里的项）"
  - "要证明一份交付 tar 里没有 AppleDouble 条目"
  - "本机 tar 只列 127 项，远端 Python tarfile 却报 254 个成员（失败信号：同一个包数出两个数）"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24dee-4d29-772d-bfcf-af92b41ffb46
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [macos-tar-copyfile-disable-appledouble, findstr-dot-wildcard-false-positive-appledouble-check]
---

# 用 `tar -t` 复查 tar 里有没有 AppleDouble 会假阴性：它列 127 项，Python tarfile 数出 254 个成员

## 主张

判断"这份 macOS 打的 tar 是否混入 `._*` 伴生条目"，不能看 `tar -tf` / `tar -tvf` 的输出——它压根不列这些条目。要用 Python `tarfile` 数成员数并与 `tar -tvf` 的行数对照：两者相等才算没有额外的伴生成员。r23 实测 `tar -tvf | wc -l` 级别的统计是 127（110 普通文件 + 5 可执行 + 12 目录），同一个包在 Windows 上 `tarfile.open(...)` 报 254 个成员，样本名字里直接就有 `._tools`、`tools/._measure_frame_rate.py`。

## 为什么

`tar -tf` 干净、`tar -tvf | grep -c '\._'` 也是 0，看起来可以发货；但解包端是按成员逐个落盘的，于是 Windows 上多出 `._dss`、`._include`、`._tools` 以及各子目录里的 `._<file>`。更坑的是清理动作：只 `del` 掉顶层那三个，子目录里的 `._afm761_doa.c` 之类还在，后续 import / 遍历仍会踩到。自检口径错了，等于把一个会被下游当成"源码里多了一批隐藏文件"的问题原样交付出去。

## 证据（切片命令 ↔ 结果，逐字）

- 本机自检"干净"：`tar -tf out/adc_replay/hardware-handoff-r23/host-r23.tar | grep -c '/\._'` → `0`；`… | grep -c '\./_'` → `0`；`tar -tvf … | awk '{print $1}' | sort | uniq -c` → `110 -rw-r--r--  5 -rwxr-xr-x  12 drwxr-xr-x`（合计 127）。
- 远端成员数翻倍：`ssh afm761-win "… python.exe -X utf8 -c \"import tarfile;t=tarfile.open('host-r23.tar')…\""` → `254`，随后两行样本名 `['._tools', 'tools', 'tools/._measure_frame_rate.py', 'tools/measure_frame_rate.py']`。
- 解包端落地：`python.exe -m tarfile -e host-r23.tar . && echo EXTRACT_OK` → `EXTRACT_OK  ._dss  ._include  ._tools  afm761-fw-…appimage`。
- 只删顶层不够：`del ._dss ._include ._tools 2>nul & … import json;from adc_replay.board_probes` → `✗ Traceback …`；接着 `dir /s /b ._*` → `…\replay-r23-20261207-0839\dss\._afm761_doa.c …`（子目录里仍在）。
- 干净样本（同一条自检口径给出正例）：`tarfile.open('host-r24.tar')` → `members 127 appledouble 0 tops ['dss', 'include', 'tools']`；Windows 解包 → `EXTRACT_OK appledouble=0 files=119 dss include tools`。

## 边界 / 反例

- 打包侧怎么修（`COPYFILE_DISABLE=1` 重打）见 `macos-tar-copyfile-disable-appledouble`；本条只讲**自检与清理口径**，两条互补不重复。
- 本条只给了"`tar -tvf` 行数 × 2 == tarfile 成员数"这一个观测（127 → 254）；别的归档若本来就有真实 `._` 文件，这个倍数关系不成立，要按名字前缀判 `._` 而不是只看计数。
- 未验证 bsdtar 是否有开关能把这些条目列出来；结论只到"别信 `tar -t` 的 0 命中"。
- Windows 侧复查别用 `findstr "._"`（`.` 是正则任意字符），见 `findstr-dot-wildcard-false-positive-appledouble-check`；`dir /s /b ._*` 才是前缀语义。
