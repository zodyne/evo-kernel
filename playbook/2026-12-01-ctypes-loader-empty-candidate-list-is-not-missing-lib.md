---
id: ctypes-loader-empty-candidate-list-is-not-missing-lib
type: lesson
status: validated
scope: global
domain: native-binding
tags: [ctypes, dlopen, dylib, packaging, diagnostics]
triggers:
  - "ctypes 后端报『无法加载 XX C API』，错误文本里『已搜索: <none>』（失败信号：候选列表是空的）"
  - "同一台机器上 find 得到 lib*.dylib，加载器却说找不到这个库"
  - "准备因为『库加载失败』去重编 native 库或怀疑产物没生成"
  - "把仓外的 native 库（vendor 目录 / 兄弟仓库 build 产物）接进 Python 包"
  - "PyInstaller 打包后 ctypes 库加载失败，要排查 sys._MEIPASS / sys.frozen 分支"
created: 2026-12-01
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23099-e41a-7566-996b-670dac75c167
last_verified: 2026-12-01
superseded_by: null
schema_version: 1
related: [dynamic-library-deliverable-must-match-loader-not-cmake-artifact, git-subtree-add-misses-ignored-artifacts]
---

ctypes 加载失败的报错里如果候选路径列表是空的（`已搜索: - <none>`），问题在"候选路径从哪来"，不在库本身——此时一次 `dlopen` 都没发生，不能据此下"库没编/库不在本机"的结论。

为什么：本会话跑 `from cpp_doa_backend import CppDoaBackend` 得到 `UNAVAILABLE 无法加载 libdoa C API；已搜索:   - <none>`，而同一次排查里 `find /Users/zodyne/Dev -maxdepth 4 -name 'libdoa.*'` 明确列出了 `/Users/zodyne/Dev/mmwave_viewer/libdoa/build/libdoa.1.2.1.dylib`、`libdoa.1.dylib` —— 库在盘上，而且就在仓外兄弟工程里。若把 `<none>` 读成"缺库"，就会去重编一个已经存在的库。

诊断顺序：
1. 先读错误里的候选数：`<none>`/空列表 ⇒ 逐个候选目录/environment 变量根本没被填充，跳过"库存在吗"这类怀疑。
2. 再 `find <开发根> -maxdepth 4 -name 'lib<x>.*'` 把库的实际位置钉下来（注意可能不在本仓，而在 `../<其他工程>/build/`）。
3. 最后才修定位：把候选路径收敛到单一锚点模块（本次新建 `mmwave_viewer/paths.py`，注释写明是"shared filesystem anchors / keep path arithmetic"集中处），并同时处理打包时的 `sys._MEIPASS` / `sys.frozen`（后续 `rg -n '__file__|sys\._MEIPASS|sys\.frozen' mmwave_viewer` 覆盖到 `firmware/flash.py`、`firmware/dialog.py`）。

边界：候选非空后仍可能因架构（arm64 vs x86_64）、SONAME、ABI 版本而 `dlopen` 失败；本条目只否掉"空候选 ⇒ 缺库"这一种误判，不替代真正的加载验证。

证据：`UNAVAILABLE 无法加载 libdoa C API；已搜索:   - <none>`；`find ... -name 'libdoa.*'` → `/Users/zodyne/Dev/mmwave_viewer/libdoa/build/libdoa.1.2.1.dylib`。
