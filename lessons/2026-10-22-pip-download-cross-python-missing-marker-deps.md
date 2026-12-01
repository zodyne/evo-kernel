---
id: pip-download-cross-python-missing-marker-deps
type: lesson
status: candidate
scope: global
domain: python-packaging
tags: [pip, wheel, offline, python-3.10, environment-markers]
triggers:
  - "在 macOS / 新 Python 上给离线 Linux + Python 3.10 目标机准备 wheel 包"
  - "pip download --python-version 3.10 --abi cp310 --platform manylinux2014_x86_64 后目标机 import 仍报 ModuleNotFoundError"
  - "离线 runner 不能联网，只能 scp wheel 过去装"
  - "requirements 里含 exceptiongroup / tomli / typing_extensions 却没被下载（失败信号）"
  - "pytest 在目标 3.10 上起不来，缺的是 3.11 以下的 backport 依赖"
created: 2026-10-22
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:ea6c8191-f715-42ed-a8a3-ebb8741bc181
last_verified: 2026-10-22
superseded_by: null
schema_version: 1
---

# 跨 Python 版本 `pip download` 漏掉按 `python_version` 条件依赖的 backport 包

**主张**：在比目标机更新的 Python 上（本例 macOS Python 3.14）用
`pip download --only-binary=:all: --python-version 3.10 --implementation cp
--abi cp310 --platform manylinux2014_x86_64` 给离线 3.10 机器备 wheel 时，
本次下载集没有自动带上按 `python_version` 条件依赖的 backport 包。传到
Python 3.10.12 的 Ubuntu 上后 import 仍失败，依次补了 `exceptiongroup`、
`tomli`、`typing_extensions` 才起来。要么显式补这些包，要么在真正的 3.10
解释器/容器里执行下载。

**为什么**：`--python-version` / `--abi` / `--platform` 主要影响 wheel 的兼容标签；
依赖解析时的环境 marker（例如 `python_version < "3.11"`）在本次跨版本下载中没有
按目标 3.10 补齐，于是这些只在旧 Python 上需要的包被漏掉。切片里的 traceback 被
截断，没有直接打出缺失模块名；但从“补这三个包后才跑起来”的顺序可以确认漏的就是
这一组。

**证据（本会话命令 ↔ 结果）**
- 下载：`python3 -m pip download --only-binary=:all: --python-version 3.10
  --implementation cp --abi cp310 --platform manylinux2014_x86_64
  -d /tmp/afm761-wheels ...`（在 macOS 上执行，命令超时后转后台完成）。
- 全部 wheel `scp` 到 `pudgetang@<lan-ip>:~/afm761-wheels` 后，目标机
  `=== import test ===` → `Traceback (most recent call last): ...`，退出码 1。
- 再下载并补 `exceptiongroup-1.3.1`、`tomli-2.5.0`；重跑 import test 仍是
  `Traceback ...`，退出码 1。
- 再补 `typing_extensions-4.16.0` 后，目标机
  `PYTHONPATH=$HOME/afm761-pydeps python3 -m pytest -q -p no:cacheprovider ...`
  在 `platform linux -- Python 3.10.12` 上跑起来（最终 `95 passed, 2 skipped,
  3 xfailed, 50 subtests`）。

**边界 / 反例**
- 目标 Python ≥ 3.11 时这些 backport 不需要，别无条件照抄。
- 更干净的修法是让下载在真实 3.10 解释器/容器里跑（marker 按该解释器求值）；
  本条记录的是“只有新解释器、必须跨版本下载”的场景。
- 切片里的 traceback 被截断，缺失模块名是按补包顺序判断的；复现时先看
  `ModuleNotFoundError` 的具体名字，再决定补哪些。
- `--only-binary=:all:` 本身会让只有 sdist 的包直接失败，这和 marker 漏包是两回事。

**失败信号（未来命中即该想起本条）**
- 目标 3.10 上 import/pytest 报 `exceptiongroup`、`tomli`、`typing_extensions` 缺失，
  而下载日志里没有这些包。
- 同一份 requirements 在新 Python 上开发正常，搬到旧 Python 的离线机就缺依赖。
- 补一个包后 import 又报下一个 backport 包缺失（本次连续补了三轮）。
