---
id: frozen-windowed-exe-probe-by-enumwindows-title
type: playbook
status: validated
scope: global
domain: windows-packaging
tags: [pyinstaller, windows, gui-smoke, enumwindows, mainwindowhandle, onefile]
triggers:
  - "无控制台 PyInstaller EXE 冒烟：启动进程的 MainWindowHandle 为 0、MainWindowTitle 为空"
  - "怀疑打包后的 GUI 没起来，但进程还活着（失败信号：拿启动进程的主窗口句柄当判据）"
  - "要证明冻结 EXE 真的显示了主窗口，而不是只看进程在不在"
  - "onefile EXE 由 subprocess 启动，父进程 pid 上找不到任何窗口"
  - "无控制台应用需要按窗口标题定位它到底起没起来"
created: 2026-12-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a2355d-f9b0-774c-89d3-41fd0df95fbe
last_verified: 2026-12-10
superseded_by: null
schema_version: 1
related: [pyinstaller-spec-validate-without-pyinstaller, cocoa-platform-verify-gl-render-errors]
---

# 冻结的无控制台 EXE 起没起来，看启动进程的 MainWindowHandle 会误判

## 主张

用 `subprocess.Popen` 启动 PyInstaller 无控制台（windowed/onefile）EXE 后，**不要**用启动进程的 `MainWindowHandle` / `MainWindowTitle` 判断 GUI 是否起来：实测拿到 `MainWindowHandle: 0`、`MainWindowTitle: ""`（进程还活着、`Responding` 字段有值），而同一个冒烟脚本改用 Win32 `EnumWindows` 枚举顶层窗口、按标题匹配，立刻找到了标题为 `AFM761 · 雷达 / 视频工作台` 的窗口。判据应是「枚举到的顶层窗口标题命中」而不是「进程的主窗口句柄非 0」。

## 为什么

`Process.MainWindowHandle` 只对「该进程持有的、当前会话可见的顶层窗口」有意义。冻结包由 bootloader 起子进程、GUI 窗口可能属于另一个 pid；从非交互（SSH）会话拉起的进程也拿不到交互桌面的主窗口关联。两类情况都表现为句柄恒 0，于是「进程在 → 窗口没起」这个错误结论会把人推去怀疑 spec/资源打包，而真正缺的只是一次顶层窗口枚举。

## 证据（切片命令 ↔ 结果）

- 同一冒烟脚本按 pid 取进程信息：
  `WINDOW DEBUG: [{"Id":12336,"CPU":4.421875,"WorkingSet":5881856,"MainWindowHandle":0,"MainWindowTitle":"","Responding":tr…`
  —— 启动的 pid 上句柄 0、标题空。
- 改用 ctypes 枚举顶层窗口（同一次 EXE 冒烟）：
  `WINDOWS_ALL: [(1114260, 5400, 'AFM761 · 雷达 / 视频工作台', False, 'C:\\Users\\lycan\\AppData\\Local\\Temp\\afm761-exe-smoke-14…`
  —— 窗口存在且标题命中；注意列表里的 pid（5400）与上面被 Popen 的那个 pid（12336）**不是同一个**，这正是只看启动 pid 会误判的原因。
- 该轮收尾结论：「已验证独立启动、正常关闭及摄像头枚举」，说明窗口判据最终取自枚举结果而非 MainWindowHandle。

## 边界 / 反例

- 枚举要按**稳定标题**匹配；标题随语言/版本变化时，匹配串会失效，此时退回「可执行文件路径 + 窗口类名」组合。
- 同一台机上多开实例时，按标题会命中多个窗口，需要再用进程路径/启动时间区分。
- `MainWindowHandle == 0` 本身不是「窗口没起」的证据，但也**不能**反过来说明窗口正常——必须看到枚举命中才算通过。
- 本条只覆盖「窗口起没起」；窗口内容/渲染是否正确要另做截图或应用内自检。
