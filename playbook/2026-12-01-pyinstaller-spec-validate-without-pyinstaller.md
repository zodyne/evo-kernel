---
id: pyinstaller-spec-validate-without-pyinstaller
type: lesson
status: validated
scope: global
domain: packaging
tags: [pyinstaller, spec, python, packaging, gate]
triggers:
  - "手写/修改 PyInstaller .spec 后想校验，机器上 `pyinstaller not installed`（失败信号）"
  - "打算为了验证打包脚本先装整个 PyInstaller 工具链"
  - "spec 里用了 `Path(SPECPATH).resolve()` 之类的路径算术，改完不确定还成立"
  - "build_windows_exe.ps1 指向新的 spec 路径，要确认 spec 仍可解析"
created: 2026-12-01
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23099-e41a-7566-996b-670dac75c167
last_verified: 2026-12-01
superseded_by: null
schema_version: 1
related: []
---

`.spec` 是纯 Python 源，没装 PyInstaller 也能拿到"语法 + 顶层路径算术没坏"的证据：用一段 python 读取并解析/执行 spec（给 `SPECPATH` 塞桩值，因为 spec 里会用 `Path(SPECPATH).resolve().parent` 定位 viewer 根），输出 `spec syntax ok: <path>` 即可当门禁。

为什么：本会话 `python3 -m PyInstaller --version || pyinstaller --version` 得到 `pyinstaller not installed`，但仍用 `python3 - <<'PY'` 遍历 `packaging/mmwave_pointcloud_viewer.spec` 与 `packaging/mmwave_viewer_console.spec` 校验，先后打出 `spec syntax ok: packaging/mmwave_pointcloud_viewer.spec` / `spec syntax ok: packaging/mmwave_viewer_console.spec`，最终 `ok packaging/...spec  ok packaging/...spec`。同期 `build_windows_exe.ps1` 被改成 `pyinstaller.exe --clean --noconfirm packaging\mmwave_pointcloud_viewer.spec`，也顺带确认了 spec 路径引用一致。

要点：
- spec 里有 `from PyInstaller.utils.hooks import collect_*`，纯 `ast.parse` 能过语法但测不到导入；要在没装 PyInstaller 的机器上跑到"顶层赋值都成立"，得把 `PyInstaller.*` 桩掉再 exec。
- `SPECPATH` 由 PyInstaller 注入，自己 exec 时必须先补一个值，否则 `Path(SPECPATH)` 直接 NameError——这个 NameError 不是 spec 写错，是校验脚手架缺变量。
- 输出一行 `spec syntax ok` 比"我看了一遍"可对账：改 spec 后重跑，静默无输出=失败。

边界：只证明 spec 可解析、顶层路径算术可求值；不证明产物能打出来，也不覆盖 datas / hiddenimports / binaries 的收集是否正确、Windows 上能否运行。真正的打包验收仍需装了 PyInstaller 的机器（本次 `pyinstaller not installed`，打包本身未验证）。

证据：`pyinstaller not installed`；随后两轮 spec 校验输出 `spec syntax ok: ...` 与 `ok ... ok`。
