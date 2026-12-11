---
id: ti-mmwave-makefile-cmd-exe-shell-linux-override
type: lesson
status: validated
scope: global
domain: build-verification
tags: [makefile, windows, linux-port, ti-mmwave, cross-platform]
triggers:
  - "TI mmWave（awr2x44P / mmwave_sdk）demo 在 Linux/Docker 里 make 报 cmd.exe: Command not found"
  - "makefile 里写着 SHELL := cmd.exe，想不改仓库就在 Linux 容器里编过"
  - "在 Linux 上构建 Windows 出厂的嵌入式工程，recipe 用了 del/copy/rmdir/powershell 等 Windows 命令"
  - "评估一个厂商 demo 工程能否直接搬进 Linux 容器构建，不确定卡点在哪"
created: 2026-10-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:ff614c5a-1678-40ac-b380-c1c7db3645d5
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [make-cc-override-cross-compiler-for-host-build]
---

# TI mmWave demo 的 makefile 把 SHELL 钉死为 cmd.exe：在 Linux 上不改仓库、用命令行变量覆盖 SHELL 即可推进构建

## 主张（一句话）

TI mmWave SDK demo（本会话为 afm761/awr2x44P）的公共 makefile 定义 `SHELL := cmd.exe`，是按 Windows cmd 写死的；在 Linux/Docker 里不要先改仓库文件，`make` 命令行覆盖 `SHELL=/bin/sh` 以及 Windows 专有命令变量（`DEL` / `COPY_CMD` / `MKDIR` 等）即可编译。

## 为什么

make 的命令行变量覆盖优先级最高，且这是厂商交付树，改回仓库会污染工作区、还会与导出包/上游 diff。先覆盖是零侵入验证手段；等确认构建链路后再决定要不要落成仓库内改动。

## 证据（切片命令 ↔ 结果）

- `grep -rn "cmd\.exe" --include="*.mak" ...` → `common/mmwave_sdk.mak:10:SHELL := cmd.exe`；同一次 grep 还命中 `makefile:181: powershell -NoProfile -ExecutionPolicy Bypass -File tools/export_awr2x44p.ps1`。
- `grep -rn "SHELLFLAGS\|SHELL\s*[:?]*="` → `common/mmwave_sdk.mak:10:SHELL := cmd.exe`、`common/mmwave_sdk.mak:11:.SHELLFLAGS := /C`。
- 直接构建：`docker exec ... objClean make`（`PROC_CHAIN=DDM`）→ `make: cmd.exe: Command not found` + `make: *** [makefile...]`。
- 覆盖后 dry-run：`make -n PROC_CHAIN=DDM SHELL=/bin/sh DEL="rm -rf" COPY_CMD="cp -f" MKDIR=...` → 正常打出 R5 真实编译命令行（`[R5 Device/Type: awr2x44P/awr2x44P] Building file: ./mss/mmwdemo_adcconfig.c` + `/opt/ti/ti-cgt-armllvm_4.0.2.LTS/bin...`）。
- 后续用封装了同样覆盖的 `/workspace/build.sh` 跑完整构建，产出 `awr2x44P_mmw_demoDDM.appimage`（376K，56 个对象）。

## 边界 / 反例

- 覆盖 `SHELL` 只换 recipe 解释器；recipe 里写死的 cmd 内建 / PowerShell 规则（如 `export_awr2x44p.ps1` 那一类导出 target）在 Linux 下仍不可用，需要等价物或绕开该 target。
- `.SHELLFLAGS := /C` 被写死在 makefile 第 11 行；若覆盖 `SHELL` 后 recipe 报奇怪的参数错误，需连 `.SHELLFLAGS` 一起覆盖（`make .SHELLFLAGS=-c SHELL=/bin/sh`）。
- 先用 `make -n`（dry-run）验证覆盖生效，再跑真构建，避免把命令解释问题误判成编译器/工具链问题。
