---
id: pyinstaller-freeze-venv-system-site-offline
type: lesson
status: validated
scope: global
domain: packaging
tags: [pyinstaller, uv, venv, offline, pyside6, freeze]
triggers:
  - "给已装好 PySide6 / pyqtgraph 的桌面应用打 PyInstaller 冻结包"
  - "uv run --with-requirements requirements.txt 卡在下载 pyside6-addons 300MB+，最后 Failed to download numpy==2.3.4（失败信号）"
  - "uvx pyinstaller --version 第一次就报 Command timed out after 45 seconds（失败信号：只是包还没下载完）"
  - "打包机网络受限 / 不想为 freezing 重新下载整套依赖"
  - "要把打包工具链固定在 build/ 下的独立 venv，不污染项目环境"
created: 2026-12-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23793-f3dc-7040-bfb4-b8213e0bb6bd
last_verified: 2026-12-04
superseded_by: null
schema_version: 1
related: [pyinstaller-spec-validate-without-pyinstaller, ps1-builder-static-assertions]
---

# 冻结环境用 `uv venv --system-site-packages` + `uv pip install --offline`，别让 uv 重解析 requirements

## 主张

在已经装好 PySide6 / numpy 的打包机上给 Python GUI 打 PyInstaller 包，冻结环境应当这样搭：`uv venv --system-site-packages --python <本机解释器> build/freeze-venv` 复用系统 site-packages，再 `uv pip install --offline` 只补打包工具，最后用 `build/freeze-venv/bin/python -m PyInstaller --noconfirm ...`。**不要**用 `uv run --no-project --with pyinstaller --with-requirements requirements.txt`：它会把 requirements 里整套依赖重新解析下载，在本机直接失败。

## 为什么

`uv run --with-requirements` 的语义是"建一个干净环境并把 requirements 装进去"，于是即使本机已有 PySide6 6.11 / numpy，它仍会去下 `pyside6-addons`(316.2MiB) 与 `pyside6-essentials`(103.1MiB)，随后在 `numpy==2.3.4` 上直接失败——一次打包前先花掉几百 MB 下载还没成功。`--system-site-packages` 把"已有依赖"变成输入（本机 PySide6 6.11 就是靠它进来的），`--offline` 又强制 uv 只用本地缓存，剩下的只是打包工具本身，链路短且可复现。

## 证据（切片命令 ↔ 结果）

- 重解析路线失败：`uv run --no-project --python /opt/homebrew/bin/python3.14 --with pyinstaller --with-requirements viewer/requirements.txt --no-progress python -c 'impo…'` ↳ `✗ Downloading pyside6-addons (316.2MiB) Downloading pyside6-essentials (103.1MiB)   × Failed to download numpy==2.3.4`。
- 走通的环境搭建：`uv venv --system-site-packages --python /opt/homebrew/bin/python3.14 build/freeze-venv` + `uv pip install --offline --python build/freeze-venv/bin/python …` ↳ `Using CPython 3.14.7 interpreter at: /opt/homebrew/opt/python@3.14/bin/python3.14 Creating virtual environment at: build/…`。
- 同一 venv 直接出包并启动：`build/freeze-venv/bin/python -m PyInstaller --noconfirm -…` ↳ `Qt 6.11.0 / cocoa / PySide6 显示：三维 · OpenGL 2.1 雷达：912600 Bd · 8N1 · 只读 · 强制 CRC32 …`；随后对 `mmwave_viewer_console` / `mmwave_pointcloud_viewer` 两个 bundle 逐个跑同一段启动输出，都打印到同一行版本信息。

## 边界 / 反例

- `--system-site-packages` 只在打包机与目标解释器同版本、且系统里的包确实是要打进包的那份时成立；换机器/换 Python 小版本就要重建 venv，否则冻结进去的是别处的二进制。
- 该 venv 只是打包工具宿主，不要在里面对项目做 `pip install -e .` 之类的开发安装，否则下次 `--offline` 结论会被污染。
- `uvx pyinstaller --version` 首次报 `Command timed out after 45 seconds` 通常只是包没下完：之后单独跑一次 `uvx --no-progress pyinstaller --version` 就返回 `6.22.3`。别据此判定"机器上不能跑 PyInstaller"。
- 本条只覆盖"环境怎么搭"；产物里到底缺不缺 datas / hiddenimports 仍需启动冒烟验证（见 related 两条）。

## 失败信号

- 打包命令的输出前半段是 `Downloading pyside6-*` 而不是 PyInstaller 的 analysis 阶段。
- `Failed to download <某个 pinned 包>`，但 `python3 -c 'import <包>'` 在本机是通的。
- `uvx <tool> --version` 被 45s 超时杀掉，同时输出停在 `Downloading …`。
