---
id: macos-pep668-pip-user-fails-use-venv
type: lesson
status: candidate
scope: global
domain: python-env
tags: [macos, pip, pep668, venv, externally-managed, homebrew]
triggers:
  - "python3 -m pip install --user <包> 退出码 1，输出末尾是 contact your Python installation or OS distribution provider"
  - "pip 报 error: externally-managed-environment，想给系统 python 临时装个依赖"
  - "macOS 上跑一次性脚本，import img2pdf / reportlab / pillow 报 ModuleNotFoundError"
  - "想加 --break-system-packages 绕过 pip 的 externally-managed 拒绝"
  - "venv 里装好了包，脚本却仍用系统 python3 跑，import 还是失败"
created: 2026-10-24
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:dcb7fd9d-b946-4d2f-a1bb-dbe726a612a2
last_verified: 2026-10-24
superseded_by: null
schema_version: 1
related: [macos-no-python-command-use-python3, pyside6-old-version-fails-on-new-python]
---

# macOS 系统 Python 上 `pip install --user` 会被 PEP 668 拒绝，改开 venv

## 主张

在 macOS 的 Homebrew python3（本会话为 3.14）上，`python3 -m pip install --user img2pdf` 直接失败（exit 1，输出末尾是 PEP 668 的 `contact your Python installation or OS distribution provider` 提示）；`--user` 并不能绕过 externally-managed 限制。正确做法是建独立 venv 再装：

```bash
python3 -m venv /tmp/pdfvenv
/tmp/pdfvenv/bin/pip install --quiet img2pdf
/tmp/pdfvenv/bin/python script.py          # 用 venv 的解释器跑，不要再用系统 python3
```

本会话换 venv 后 `img2pdf` 安装成功，后续脚本一直用 `/tmp/pdfvenv/bin/python` 运行并通过。

## 为什么

PEP 668 让发行版/包管理器把系统 Python 标记为 externally managed，pip 拒绝写入其 site-packages（含 `--user` 目录），以免破坏包管理器托管的依赖。`--break-system-packages` 能绕过但会把系统环境弄脏；一次性任务用 venv 隔离成本极低。

## 边界

- 切片里 pip 的 stderr 被 `tail -3` 截断，只看到 PEP 668 的 `note:` 行，没看到 `error: externally-managed-environment` 原文；结论依据「exit 1 + 该 note + 同机 venv 成功」。
- 用 venv 后必须显式调 `/tmp/pdfvenv/bin/python`；继续写 `python3 script.py` 仍会 `ModuleNotFoundError`（本会话未踩，属预防性提醒）。
- 若只是要装 CLI 工具（而非 Python 库），优先 `brew install` / `pipx`，不在本条范围。

## 证据（切片命令 ↔ 结果）

- `python3 -c "import img2pdf ..."` → exit 1（系统 python 没有 img2pdf）。
- `python3 -m pip install --user --quiet img2pdf` → exit 1，stderr 末尾 `note: If you believe this is a mistake, please contact your Python installation or OS distribution provider`。
- `python3 -m venv /tmp/pdfvenv && /tmp/pdfvenv/bin/pip install --quiet img2pdf` → 成功；随后切片中出现 `/tmp/pdfvenv/lib/python3.14/site-packages/img2pdf.py`，且多轮 `cd ... && /tmp/pdfvenv/bin/python /tmp/make_a3_pdf.py ...` 正常产出 PDF。
