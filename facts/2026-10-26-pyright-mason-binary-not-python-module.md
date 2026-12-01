---
id: pyright-mason-binary-not-python-module
type: fact
status: validated
scope: global
domain: python-tooling
tags: [pyright, mason, tool-discovery, find-spec, command-v]
triggers:
  - "想确认本机 pyright/basedpyright 是否可用，准备用 Python importlib.util.find_spec 判断"
  - "`python3 -c 'importlib.util.find_spec(\"pyright\")'` 返回 None，据此判定 pyright 没装（失败信号）"
  - "在 nvim/Mason 环境里找 pyright 可执行文件，不确定它是不是 Python 包"
  - "CI/本地脚本要把 pyright 串进验收，纠结用 `python -m pyright` 还是直接 `pyright`"
  - "`command -v pyright` 有路径但 Python import 不到（失败信号）"
created: 2026-10-26
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:3601e633-b6a1-41e6-95c9-7cef7c538b9d
last_verified: 2026-10-26
superseded_by: null
schema_version: 1
related: []
---

# pyright 是 Mason 的独立可执行文件，`find_spec` 返回 None 不代表没装

**主张**：本机 pyright 由 Mason 安装在 `/Users/zodyne/.local/share/nvim/mason/bin/pyright`，是独立可执行文件而不是可 import 的 Python 包；`importlib.util.find_spec("pyright")` / `find_spec("basedpyright")` 返回 `None` 不能用来判定 pyright 不可用。要确认可用性，用 `command -v pyright` 或直接运行 `pyright`。

**为什么**：`importlib.util.find_spec` 只查 Python 的模块搜索路径（sys.path）；Mason 把 pyright 作为 standalone/node 可执行文件放到 `~/.local/share/nvim/mason/bin`，它只在 PATH 上，不在 sys.path 里。两条查找通道覆盖的对象不同。

**证据（本会话命令 ↔ 结果）**
- `python3 -c 'import importlib.util; print(bool(importlib.util.find_spec("pyright")))'` → `False`。
- `python3 - <<'PY' ... print(importlib.util.find_spec('pyright')); print(importlib.util.find_spec('basedpyright')) ... PY` + `command -v pyright` → `None` / `None` / `/Users/zodyne/.local/share/nvim/mason/bin/pyright`。
- 随后直接运行 `pyright spc865_offline tests`，命令能正常执行并输出类型诊断（首次报错，修复后为 `0 errors, 0 warnings, 0 informations`）。

**边界 / 反例**
- 本机事实，不代表所有环境：如果 pyright 是用 pip 装进当前解释器的，`find_spec` 可能返回非 None，`python -m pyright` 也可能可用。
- `command -v pyright` 只证明 PATH 上有这个可执行文件，不证明它的版本、配置或类型检查结果正确；仍需实际跑一次。
- Mason 的路径是本机安装位置；换机器/换 Mason 根目录后路径会变，判据应是 `command -v`，不是硬编码路径。
