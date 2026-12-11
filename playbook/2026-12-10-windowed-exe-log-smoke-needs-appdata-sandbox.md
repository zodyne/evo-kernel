---
id: windowed-exe-log-smoke-needs-appdata-sandbox
type: playbook
status: validated
scope: global
domain: windows-packaging
tags: [pyinstaller, windows, 无控制台, appdata, 日志, smoke-test]
triggers:
  - "无控制台 windowed EXE 冒烟，stdout 什么都没有（失败信号：拿不到任何输出）"
  - "冻结 EXE 启动后没窗口/立刻退出，需要看应用自己的日志"
  - "同一个 EXE 多轮冒烟，日志互相覆盖，分不清哪一轮的结论"
  - "要证明打包后的 EXE 里自检项/设备枚举真的跑过，而不是只看进程还在"
  - "PyInstaller 同时出 console 与 windowed 两个 spec，要验 windowed 那一份"
created: 2026-12-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a2355d-f9b0-774c-89d3-41fd0df95fbe
last_verified: 2026-12-10
superseded_by: null
schema_version: 1
related: [pyinstaller-spec-validate-without-pyinstaller, frozen-windowed-exe-probe-by-enumwindows-title]
---

# 无控制台 EXE 的冒烟证据在沙箱化的 appdata 日志里，不在 stdout

## 主张

冒烟 PyInstaller **windowed**（无控制台）EXE 时，先把 appdata 类环境变量指向一次性临时目录（本例 `C:\Users\lycan\AppData\Local\Temp\afm761-exe-smoke-<随机>`），再启动 EXE，然后从**该沙箱内**的应用日志取判据：`LOG: …\afm761-exe-smoke-14lxmkm7\diagnostic-appdata\AFM761Viewer\Logs\…`。同一套 harness 用「EXE 内自检的退出值行」做结论，例如 `EXE_HELP_EXIT: 0`、`device-enumeration EXIT 0` + 对应 LOG 路径。windowed 构建没有控制台可读，stdout/`print` 拿不到任何东西；不重定向 appdata 则多轮冒烟会写同一个日志目录，事后无法归因。

## 为什么

windowed EXE 的 Python 进程即使 `print` 也没人接；真正的运行痕迹（启动阶段、设备枚举、异常栈）只落在应用自己写的日志文件里，而日志路径来自 `%APPDATA%`/`%LOCALAPPDATA%`。把这两个变量指到每次新建的沙箱目录，同时拿到两件事：**每轮独立、可回看的日志**，以及**不污染开发机真实用户配置**（否则冒烟会改到真实 settings/logs）。判据必须取日志内容或 EXE 内自检的显式输出行，不能拿「进程起来了」代替。

## 证据（切片命令 ↔ 结果）

- `SANDBOX: C:\Users\lycan\AppData\Local\Temp\afm761-exe-smoke-14lxmkm7` / `LOG: C:\Users\lycan\AppData\Local\Temp\afm761-exe-smoke-14lxmkm7\diagnostic-appdata\AFM761Viewer\Logs\…`
  —— 沙箱与日志同源，日志目录名 `diagnostic-appdata` 表明这一轮把 appdata 指到了沙箱（切片未显示具体是 `APPDATA` 还是 `LOCALAPPDATA`）。
- `EXE_HELP_EXIT: 0` + `LOG: …\afm761-exe-smoke-14lxmkm7\diagnostic-appdata\AFM761Viewer\Logs\…`
  —— 用 EXE 内自检的显式输出行判定，而不是外部看进程。
- `device-enumeration EXIT 0` / `LOG: …\afm761-exe-smoke-14lxmkm7\device-enumeration\AFM761Viewer\Log…`
  —— 同一个沙箱根下按子场景再分目录，多轮互不覆盖。
- 另有一条 GUI 冒烟把窗口快照落到 `.pytest_cache/remote-sync/windows-workspace.png`（bytes: 62921），说明「窗口层」与「日志层」是两套独立证据，需分别取。

## 边界 / 反例

- 沙箱只隔离 appdata；如果应用还写注册表、`ProgramData` 或用户目录其它位置，需要一并隔离，否则「干净环境」是假的。
- 日志里的 `EXIT 0` 行是应用自检自己打的，不是进程退出码；windowed 进程被强杀时反而可能看不到这一行——缺行就判不通过，不要当成通过。
- 该做法要求应用确实写日志文件；纯 `print` 的冻结程序在 windowed 模式下没有可读输出，只能改成写文件或用 console spec 复跑。
