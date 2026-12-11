---
id: ps1-builder-static-assertions
type: lesson
status: validated
scope: global
domain: packaging
tags: [powershell, static-check, windows-build, pyinstaller, verification-gate]
triggers:
  - "在 macOS/Linux 上改只给 Windows 跑的 build_windows_exe.ps1，没法实际执行验证（失败信号：交付里只有『脚本看起来没问题』）"
  - "打包脚本要同时产出两个入口（GUI + console），需要机械确认两条构建调用都还在"
  - "构建脚本声称支持『Python 3.11+』，要断言里面没有写成只有本机才有的高版本"
  - "radar-only / 纯前端这类裁剪改造后，要确认构建脚本不再引用相机、ADC、固件初始化"
  - "想用一条可复跑的命令确认 ps1 里同时『必须有』和『必须没有』的内容，而不是逐个肉眼 grep"
created: 2026-12-03
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a239f7-e328-7040-bfb4-b83c0e15a323
last_verified: 2026-12-03
superseded_by: null
schema_version: 1
related: [pyinstaller-spec-validate-without-pyinstaller, pyflakes-absent-ast-unused-code-check]
---
# 跑不了的 Windows 构建脚本，用读文本的静态断言当验收闸门

## 主张

当构建脚本只能在目标平台（Windows/PowerShell）执行、本机无法运行时，**不要**把"我通读过一遍"当验收；用同语言（Python）把脚本 `read_text()` 出来，对若干条硬性约束做断言，通过后打印一行 `Windows builder static checks ok: ...`，把结论变成可复跑的命令。

可断言的约束（本次实例）：产物两个（GUI + console 入口都在）、最低解释器版本（Python 3.11+，不写死 3.14）、以及**禁止出现**的内容（相机/ADC/固件初始化）。

## 为什么

- macOS 上既没有 PowerShell 也没有 PyInstaller（本次 `find_spec` 显示 `PyInstaller: False`），构建脚本的执行路径根本走不到，"看起来对"没有任何证据强度。
- 断言覆盖的是**本次改造的语义边界**（radar-only 拆分后不许再拉起相机/ADC/固件），这正是人工通读最容易漏、又最该被机械化的一条。
- 一行 ok 是可交付、可复核的闸门输出；后续任何人改脚本重跑同一条命令即可回归。

## 证据（切片命令 ↔ 结果）

```
python3 -B -c '
from pathlib import Path
root = Path("/Users/zodyne/Dev/afm761-dev/viewer")
s = (root / "build_windows_exe.ps1").read_text()
for mode ...'
→ Windows builder static checks ok: both outputs, Python 3.11+, no camera/ADC/firmware setup
```

前置事实同一会话内已探明：`python3` 为 3.14.7 且 `{'PyInstaller': False, 'PySide6': True, ...}` —— 本机确实装不出 Windows 构建链，所以走静态断言而非实际构建。

## 边界

- 文本断言只证明"文本里有/没有这些字样"，**不证明**脚本语法正确、更不证明能构建出产物；ps1 语法错误仍需 Windows 侧执行或 PSScriptAnalyzer。
- 断言写在一次性命令里（未落成仓库脚本）时，回归依赖有人重跑；要长期当闸门得进仓库。
- 被断言的字样若在注释里也出现，"必须没有"类断言会误判——必要时先剥注释或按行过滤。

## 证据链接

- 会话切片：`session:01a239f7-e328-7040-bfb4-b83c0e15a323`，命令块 7（`build_windows_exe.ps1` 静态检查）与其结果行；命令块 2（`PyInstaller: False`）。
- 写/改文件清单：`viewer/build_windows_exe.ps1`、`viewer/packaging/pyinstaller_common.py`、`viewer/packaging/runtime_hook.py`。
