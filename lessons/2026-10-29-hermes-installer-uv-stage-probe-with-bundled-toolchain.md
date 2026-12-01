---
id: hermes-installer-uv-stage-probe-with-bundled-toolchain
type: lesson
status: candidate
scope: global
domain: llm-tooling
tags: [hermes, installer, uv, venv, debugging]
triggers:
  - "hermes 安装器长时间停在 python / npm / ffmpeg / cua-driver 的下载进度条"
  - "想判断安装器卡住是网络问题、uv 问题还是安装器流程问题"
  - "export UV_HTTP_TIMEOUT 后安装器仍卡在同一阶段（失败信号：不知道 export 有没有传进去）"
  - "~/.hermes/tools 下已有自带 uv 和 python，想单独验证它们能不能用"
  - "要复现安装器的依赖解析/建 venv 步骤而不重跑整个 install.sh"
created: 2026-10-29
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:32ee45cd-5448-45de-bba1-08a8290736fe
last_verified: 2026-10-29
superseded_by: null
schema_version: 1
related: [hermes-installer-git-https-hang-use-ssh-repo-url, uv-lock-outdated-check-uv-version-first]
---

# 安装器卡在依赖阶段：用 `~/.hermes/tools` 自带 uv + python 建 /tmp venv 做隔离探针

**主张**：hermes 安装器长时间停在依赖下载/venv 阶段时，先别重跑整个 `install.sh`：用安装器自己落下的工具链跑一次最小探针 ——

```
~/.hermes/tools/uv-0.13.5-darwin-arm64/uv venv /tmp/uvtest \
  --python ~/.hermes/tools/python-3.14.9+20261021-darwin-arm64/bin/python3.14
```

本次该命令成功（`Using CPython 3.14.9 interpreter at: …` / `Creating virtual environment…`），并且直接 `curl` `uv.lock` 里锁定的 wheel（pyparsing 3.3.2）得到 HTTP 200、下载 120 K。这两步合起来说明 **uv 本体、解释器、到 PyPI 的网络都可用**，怀疑范围因此收窄到安装器自己的 PM 流程/配置层，而不是「网断了」。

**为什么**：安装器把 uv 和 python 解包到 `~/.hermes/tools/<name>-<version>-<arch>/`，都是可直接执行的独立二进制；用它们复现「建 venv + 拉一个锁定的 wheel」就把变量缩到最小。相比「再跑一遍安装器看会不会过」（每轮几分钟且要重 clone），一次探针几十秒就能排除三类常见原因。

**边界 / 反例**：

- 探针成功 ≠ 安装器能成功。本次没有据此定位根因，也没有证明 `UV_HTTP_TIMEOUT` 是否被安装器内的 uv 继承。
- 切片里 `pm/index_config.py` 的 docstring 以 `PM strips ambient UV_* so a caller's uv …` 开头（截断），`pm/environment.py` 的 `_base_environment` 也写着 `Ambient UV settings never …`。这提示 shell 里 export 的 `UV_*` 可能传不进安装器子进程，但这是**待验证线索**，不要当成「export 无效」的结论。
- 只验证了 darwin-arm64 + uv 0.13.5 + python 3.14.9 这一组版本；`tools/` 下目录名带版本号，换版本后路径要重新 `ls`，不要写死。
- 探针只建空 venv，没有 `uv sync` 整套依赖；它能排除网络/二进制故障，不能排除某个具体包的解析问题。

**证据（本会话切片，命令 ↔ 结果）**：

- `$ ls ~/.hermes/tools/uv-0.13.5-darwin-arm64/` → `uv`、`uvx`；`$ ls ~/.hermes/tools/python-3.14.9+20261021-darwin-arm64/bin/python*` → `…/bin/python`、`…/bin/python3.14`。
- `$ rm -rf /tmp/uvtest && UV_HTTP_TIMEOUT=120 ~/.hermes/tools/uv-0.13.5-darwin-arm64/uv venv /tmp/uvtest --python ~/.hermes/tools/python-3.14.9+20261021-darwin-arm64/bin/python3.14` → `Using CPython 3.14.9 interpreter at: … Creating virtual environment…`。
- `$ rg -n -A6 '^name = "pyparsing"' ~/.hermes/hermes-agent/uv.lock` → `5206:name = "pyparsing"` / `5207-version = "3.3.2"` / `5208-source = { registry = "https://pypi.org/simple" }`。
- `$ curl -sS -I --max-time 20 https://files.pythonhosted.org/packages/…/pyparsing-3.3.2-py3-none-any.whl` → `HTTP/1.1 200 Connection established` + `HTTP/2 200`。
- `$ curl -sS --max-time 60 -o /tmp/pyparsing-3.3.2.whl '<同一 URL>'` → `-rw-r--r--@ … 120K … /tmp/pyparsing-3.3.2.whl EXIT:0`。
- 收尾清理：`$ rm -rf /tmp/uvtest /tmp/pyparsing-3.3.2.whl /tmp/hermes-usage.json` → `temp test files removed`。
