---
id: cmd-exe-set-quoted-value-trailing-space
type: lesson
status: candidate
scope: global
domain: shell
tags: [cmd, windows, ssh, environment-variable, build]
triggers:
  - "ssh 到 Windows 后用 cmd.exe 一条命令 set VAR=<路径> 再调构建工具，报 '<路径前段>' 不是内部或外部命令"
  - "cmd 里刚 set 的路径变量展开后中间莫名多一个空格（如 C:/ti/ccs1250 /ccs/utils/bin/gmake）"
  - "通过 ssh/cmd 传 CCS_INSTALL_PATH、SDK 根或工具链路径给 makefile/gmake"
  - "变量明明 set 了，gmake/编译器还是报找不到（同一条命令里 set 与调用用 && 相连）"
created: 2026-10-13
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:833170dc-c3d8-4eb3-9730-c3cbf28da273
last_verified: 2026-10-13
superseded_by: null
schema_version: 1
---

# cmd.exe 里 `set VAR=value && ...` 会把 `&&` 前的空格算进变量值：用 `set "VAR=value"`

## 主张（一句话）

在 cmd.exe 的一条命令行里用不带引号的 `set VAR=value && next` 设置路径变量时，cmd 会把 `&&` 前那个空格也算进变量值，后续 `$(VAR)/ccs/utils/bin/gmake` 展开成 `C:/ti/ccs1250 /ccs/utils/bin/gmake`，于是报 `'C:/ti/ccs1250' 不是内部或外部命令`；写成 `set "VAR=value"` 后同一条命令即可正常执行。

## 为什么

`set VAR=value` 的值以行尾或下一个 `&` 为界，`&&` 前的分隔空格因而属于值本身。变量再拼接路径时，空格出现在路径中段，cmd 把整串当成「命令名 + 参数」切开，前半段不是可执行文件。报错文本指向路径前半段而不是「有空格」，很容易误判成路径写错或引号问题。

## 证据（切片命令 ↔ 结果）

- 失败（不带引号）：`ssh … 'cd /d C:\Users\lycan\…\make\awr2e44p-main && set CCS_INSTALL_PATH=C:/ti/ccs1250 && python tools\gen_mss_autogen.py …'` 能生成清单，但随后检查产物 → `找不到文件 --- log tail  C:/ti/ccs1250 /ccs/utils/bin/gmake PROC_CHAIN=DDM objClean  'C:/ti/ccs1250' 不是内部或外部命令，也不是可运行的程序`（gmake 路径被空格切开）。
- 成功（带引号 + 显式 gmake 路径）：`ssh … '… && set "CCS_INSTALL_PATH=C:/ti/ccs1250" && C:\ti\ccs1250\ccs\utils\bin\gmake …'` → `ssh-rc=0` 并列出 `awr2x44P_mmw_demoDDM.appimage`、`awr2x44P_mmw_demo_dssDDM.xe66`、`awr2x44P_mmw_demo_dss_cm4DDM.xem4`。

## 边界 / 反例

- 若命令写成 `set VAR=value&next`（`&` 前无空格）或 set 单独一行，不会产生尾随空格，本条不适用。
- 本会话成功那条同时用了引号和 gmake 全路径，若要单因归因，可只改引号再跑一次对照。
- 变量已经设置过再被引用不会自动膨胀；坑只出现在 `set` 那条语句的解析上。
