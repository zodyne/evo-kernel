---
id: python-test-result-must-name-the-interpreter
type: lesson
status: validated
scope: global
domain: python-packaging
tags: [pytest, venv, interpreter, afm761-viewer, verification-gate]
triggers:
  - "项目 .venv 里 pytest 失败，换系统 python3 跑同一套就全绿（失败信号：准备直接去改代码）"
  - "双解释器仓库（.venv vs 系统 python3）要跑全量验收，不确定该用哪个解释器"
  - "uv venv / uv pip install 新建环境失败，想退回系统解释器跑测试"
  - "复述『测试通过』时只有 passed 行，没写解释器路径和版本"
  - "同一套测试两次结论不同，怀疑是环境差异还是代码回归"
created: 2026-12-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24024-0f16-765d-b149-b2eb8aaf2026
last_verified: 2026-12-05
superseded_by: null
schema_version: 1
related: [python314-pyside6-611-pyqtgraph-014-compat, macos-no-python-command-use-python3]
---

# 同一套 pytest 在两个解释器下结论相反：测试结论必须带解释器路径与版本

## 主张

`/Users/zodyne/Dev/afm761-dev/viewer` 里，`.venv/bin/python`（3.11.15）跑 `python -m pytest -q` 出现 3 个失败，而系统 `python3`（Homebrew 3.14，已装 PySide6 6.11.0 / numpy 2.3.4 / pyqtgraph 0.14.0）跑同一套命令全绿。**任何"测试红了/绿了"的结论都要同时写出解释器路径与版本**；只报 `passed/failed` 行的结论在双解释器仓库里不可归因，更不能据此直接去改代码或宣布修复。

## 为什么

同一份源码在不同解释器上跑出相反结果，说明"红/绿"这个信号本身还混着环境变量：解释器版本决定能装哪个 ABI 的 wheel（PySide6 按 CPython ABI 分发），也决定 venv 里那一套包是旧的还是新的。不标明解释器时，红=代码坏、绿=代码好这两个推断都不成立；本会话随后的一串动作（尝试 `uv venv` 建新环境 → 枚举 `type -a python3` → 改用系统 `python3` 跑测试）正是在把"环境差异"从"代码回归"里剥离出来，而不是先改代码。

## 证据（切片命令 ↔ 结果）

- `$ .venv/bin/python -V; git status --short --untracked-files=no; ...` ↳ `Python 3.11.15 95407eb fix: 扩大 Viewer 的 Windows 串口接收缓冲 ...`
- `$ .venv/bin/python -m pytest -q` ↳ `✗ .................................................FFFs................... [ 96%] ...`
- `$ UV_PROJECT_ENVIRONMENT="$(mktemp -d ...)"; uv venv --python .venv/bin/...` ↳ `✗ ... Using CPython 3.11.15 interpreter at: .venv/b...`（建独立环境没成功）
- `$ VENV=...; uv pip install --python "$VENV/bin/python" 'numpy>=1.26,<3' 'PySide6-Essentials>=6.8,<7' ...` ↳ `✗ ... Resolved ...`（依赖安装也没成功）
- `$ type -a python3 python3.11 ...` ↳ `python3 is /opt/homebrew/opt/python@3.14/bin/python3`（排在最前）
- `$ python3 -m pytest -q` ↳ `........................................................s............... [ 91%] .......`（全绿，一个 skip）
- `$ ... python3 -c 'import PySide6, numpy, pyqtgraph; print(...)'` ↳ `6.11.0 2.3.4 0.14.0`

## 边界 / 反例

- 切片只证明"两侧结论相反"，**没有**证明两次运行之间有没有代码改动，所以不能据此断言"`.venv` 一定跑不过"或"系统 python3 一定是对的"。本条只主张：结论必须标注解释器，否则无法归因。
- 反过来也成立：某次系统 python3 全绿不等于 `.venv`（真实依赖环境）里的代码没问题——如果交付目标是那个 venv，仍需在该解释器上复跑。
- 本条不覆盖"该修 venv 还是修代码"的决策；`uv venv`/`uv pip install` 在本会话都没成功，退回系统解释器是当时的权宜路径，不是长期方案（长期仍应把依赖钉在一个可复现环境里，见 related 的版本组合条目）。
