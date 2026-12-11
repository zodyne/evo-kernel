---
id: uvx-offline-fails-on-uncached-tool
type: lesson
status: validated
scope: global
domain: tooling
tags: [uv, uvx, offline, ruff, black, cache]
triggers:
  - "uvx --offline ruff / uvx --offline black 报 No solution found when resolving tool dependencies"
  - "离线或受限网络下想跑 lint/格式化，不确定 uv 缓存里有没有这个工具"
  - "看到『not found in the cache』就怀疑是项目依赖或 pyproject 写错（失败信号）"
  - "uvx --offline 失败后想改用别的离线替代（已装工具 / 自研检查）"
created: 2026-12-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24024-0f16-765d-b149-b2eb8aaf2026
last_verified: 2026-12-05
superseded_by: null
schema_version: 1
related: [pyinstaller-freeze-venv-system-site-offline]
---

# `uvx --offline` 对未缓存的工具会直接解析失败，不是代码或配置错误

## 主张

`uvx --offline <tool>` 只对已进 uv 缓存的工具有效。本会话 `uvx --offline ruff ...` 直接失败并给出缓存缺失的明确原因（`No solution found when resolving tool dependencies: Because ruff was not found in the cache`），而同一次会话里不带 `--offline` 的 `uvx black --version` 正常输出 `black, 26.10.1`。所以看到这条报错时，第一步是判"工具没缓存"，而不是去查项目依赖、pyproject 或代码风格配置。

## 为什么

`uvx` 默认是"临时环境里装完即跑"，解析阶段要能拿到该工具的 wheel；`--offline` 把这个来源掐成只剩本地缓存。缓存里没有时，解析器给的错误看起来像依赖冲突（`No solution found when resolving tool dependencies`），极易被误读成"项目依赖写坏了"。把失败原因归到缓存后，处置就只剩两条：去掉 `--offline`（允许在线拉取），或换成环境里已装/不依赖网络的手段。

## 证据（切片命令 ↔ 结果）

- `$ git diff --check; python3 -c 'import PySide6, numpy, pyqtgraph; print(...)'; uvx --offline r...` ↳ `✗ 6.11.0 2.3.4 0.14.0   × No solution found when resolving tool dependencies:   ╰─▶ Because ruff was not found in the cache`
- `$ uvx black --version; git diff --stat` ↳ `black, 26.10.1 (compiled: yes) Python (CPython) 3.12.13 ...`（不带 `--offline` 可用；随后多轮 `uvx black --check` 正常返回 `All done!`）
- 当次会话的替代路径是把格式/测试门禁落回本地已有解释器：`python3 -m pytest -q` 与 `git diff --check` 均正常返回。

## 边界 / 反例

- 切片只证明 `ruff` 不在缓存、`uvx black` 能跑；没有给出 uv 缓存目录状态与网络状态，因此**不能**断言"`uvx` 一定需要联网"——`black` 那次可能是缓存命中。
- 反过来，缓存里有工具时 `--offline` 是可靠的（切片未覆盖该路径，属未验证）。
- 本条不含"如何预热缓存 / 缓存放在哪"的操作步骤；也不主张放弃 ruff 改用别的 linter，切片里 ruff 最终没有跑成。
