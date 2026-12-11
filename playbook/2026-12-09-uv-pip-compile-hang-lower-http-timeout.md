---
id: uv-pip-compile-hang-lower-http-timeout
type: lesson
status: validated
scope: global
domain: python-packaging
tags: [uv, pypi, timeout, retry, network, dependency-resolution]
triggers:
  - "uv pip compile / uv pip install 长时间无输出，最后只拿到 Command timed out（失败信号：没有任何 URL 或原因）"
  - "受限网络下解析 requirements，要判断是网不通、索引慢还是依赖无解"
  - "uv 报 Failed to fetch: https://pypi.org/simple/<pkg>/ … Caused by: error sending request"
  - "想用 UV_HTTP_TIMEOUT / UV_HTTP_RETRIES 把挂死的依赖解析变成快速可诊断的失败"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23f58-37b6-75d3-88b8-939009982773
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [hermes-installer-uv-stage-probe-with-bundled-toolchain, pyinstaller-freeze-venv-system-site-offline, uv-pip-python-flag-targets-venv]
---

# `uv pip compile` 挂到超时时，先把 HTTP 超时/重试压低，让「卡住」变成一条指名 URL 的报错

**主张**：`uv pip compile` 解析依赖卡住不动时，别原样重跑等它再超时——加 `UV_HTTP_TIMEOUT=6 UV_HTTP_RETRIES=0` 再跑一次，把「无信息的挂死」换成「哪个索引 URL 连不上」的显式错误。本会话第一次解析 `nuscenes-devkit`/`torch`/`torchvision` 只拿到 `Command timed out after 65 seconds`；压低超时后立刻得到 `error: Failed to fetch: https://pypi.org/simple/filelock/ … error sending request for url (https://pypi.org…`。

**为什么**：默认的超时/重试策略下，每个不可达的索引请求都要耗很久，多个包相乘就超过命令级超时；被 harness kill 掉时**没有任何诊断信息**，于是「网络不通」「索引慢」「依赖无解」三种完全不同的原因长得一样。低超时 + 零重试把每个失败请求的成本压到秒级，错误里直接带 URL，能把排查范围一次收窄到「这条索引链路不通」。

**边界 / 反例**：

- 第二次命令同时把 requirements 从三行减到两行（去掉了 `torchvision`），所以「变快」**不能全归因**于这两个环境变量；能确定归因的是报错形态——从无信息的 timeout 变成指名 `https://pypi.org/simple/filelock/` 的 fetch 失败。
- 低超时 + 零重试只适合**定位**，不适合真正安装：弱网下本来能过的请求会被打掉，装包时应该用正常超时或换镜像/代理。
- 这条只说明解析阶段卡住时的诊断路径；它不解释为什么 `/simple/` 不通，也不证明项目依赖无解。

**证据**（session 01a23f58 切片，命令 ↔ 结果）：

- 挂死：`printf 'nuscenes-devkit\ntorch\ntorchvision\n' | uv pip compile - --python 3.11 --no-python-downloads --no-build --no-cache --no-head…` ↳ `✗ Command timed out after 65 seconds`
- 快速失败：`printf 'nuscenes-devkit\ntorch\n' | UV_HTTP_TIMEOUT=6 UV_HTTP_RETRIES=0 uv pip compile - --python 3.11 --no-python-downloads --no-buil…` ↳ `✗ error: Failed to fetch: https://pypi.org/simple/filelock/   Caused by: error sending request for url (https://pypi.org…`
