---
id: pypi-json-metadata-instead-of-resolver
type: lesson
status: validated
scope: global
domain: python-packaging
tags: [pypi, json-api, requires-python, wheel, dependency-resolution, uv]
triggers:
  - "只需要确认某个包支持哪个 Python 版本 / 有没有本平台 wheel，却在跑完整的依赖解析"
  - "uv pip compile / pip 解析依赖超时或 Failed to fetch（失败信号：想靠 resolver 回答元数据问题）"
  - "规划 PyTorch / nuscenes-devkit 这类重依赖环境，想先判断版本与 Python 下限能不能对上"
  - "simple index 抓不动，需要一条单请求就能拿到版本与平台标签的替代路径"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23f58-37b6-75d3-88b8-939009982773
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [pyside6-old-version-fails-on-new-python, pip-download-cross-python-missing-marker-deps, uv-pip-compile-hang-lower-http-timeout]
---

# 问「支持哪个 Python / 有没有本平台 wheel」用 PyPI JSON 元数据，不要动用 resolver

**主张**：只需要包级元数据（`requires_python`、wheel 文件名/平台标签、最新版本）时，直接用 `urllib`/`curl` 查 PyPI 的 JSON 元数据接口，一个请求就能回答；不要为此跑 `uv pip compile`。本会话 resolver 在 65s 时被超时杀掉，下一次重试还报 `https://pypi.org/simple/filelock/` 连不上，而同一时段的 JSON 元数据查询正常返回 `torch 2.15.0 requires Python >=3.11` 与 `torch-2.15.0-cp311-cp311-macosx_14_0_arm64.whl`。

**为什么**：resolver 要把整棵依赖树的 simple index 都走一遍，任何一个包的索引页不通就整体失败；元数据查询是**单包单请求**，返回的 `requires_python` + wheel 平台标签正好是「这套环境能不能装」的判据（例如 Python 3.11 下限、macOS arm64 cp311 wheel 是否存在）。用它先判可行性，再决定要不要为装包去修网络。

**边界 / 反例**：

- JSON 元数据不解析传递依赖、也不下载任何东西；真正安装仍必须走 resolver（或离线 wheel 包）。
- 本会话两条路径相隔几十秒，不能排除「JSON 恰好通、`/simple/` 恰好不通」的瞬时网络状态；要断言这是常驻差异，需要重复对照。
- 切片把命令里的 URL 截断在 `https://pypi.o`，但输出字段（`requires Python >=3.11` + 带 `cp311-macosx_14_0_arm64` 标签的 wheel 文件名）是 PyPI JSON 元数据的形态；引用时不要改写成「我确认了这个具体 endpoint」。

**证据**（session 01a23f58 切片，命令 ↔ 结果）：

- 元数据路径成功：`python3 -B - <<'PY' … urllib.request.urlopen(f'https://pypi.o…` ↳ `torch 2.15.0 requires Python >=3.11   torch-2.15.0-cp311-cp311-macosx_14_0_arm64.whl torchvision 0.29.2 requires Python …`
- resolver 路径失败（同一会话）：`uv pip compile - --python 3.11 …` ↳ `✗ Command timed out after 65 seconds`；再跑 ↳ `✗ error: Failed to fetch: https://pypi.org/simple/filelock/   Caused by: error sending request for url (https://pypi.org…`
