---
id: gitignored-generated-source-list-fresh-clone-build
type: lesson
status: validated
scope: global
domain: build-verification
tags: [gitignore, generated-file, fresh-clone, build, ti-mmwave]
triggers:
  - "fresh clone 后构建对象/二进制不完整，关键对象缺失（如 mss_main、mmw_cli）"
  - "构建依赖的源清单文件（*_autogen.mk / *_sources.mk）用 git ls-files 查为空"
  - "仓库的 generated 目录已入库，但某个生成清单文件被 .gitignore 排除"
  - "要判断 clone 后能不能直接 make，还是必须先跑一遍生成器"
created: 2026-10-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:ff614c5a-1678-40ac-b380-c1c7db3645d5
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [commit-reproducible-artifacts-verify-determinism]
---

# fresh clone 构建缺对象时，先查该构建清单是不是被 .gitignore 排除的生成文件

## 主张（一句话）

仓库里可能有意把「生成物」排除出版本控制：`mss/mss_autogen.mk`（MSS 源清单）被 `.gitignore` 第 30 行排除且 `git ls-files` 为空，fresh clone 后必须先用生成器把它造出来再构建，否则构建清单天然不完整；不要把缺失的对象误诊为源码缺失。

## 为什么

生成目录（`mssgenerated/`、`dssgenerated/`、`m4generated/`）是入库的，唯独 `mss_autogen.mk` 不入库——这种「一半入库一半忽略」最容易误导：clone 出来的树看起来完整，makefile 却少拿到一份源清单文件，表现为编译/链接结果里缺少 `mss_main`、`mmw_cli` 等关键对象。判据是机械的：`git ls-files <file>` 为空 + `.gitignore` 有对应规则。

## 证据（切片命令 ↔ 结果）

- `git ls-files mss/mss_autogen.mk` → 输出为空（切片标注 `空=未入库`）；同一条命令里 `grep -n "autogen\|generate" .gitignore` 命中 `30:mss/mss_autogen.mk`。
- 对照：`git ls-files awr2e44p-main/mss/mssgenerated awr2e44p-main/dss/dssgenerated awr2e44p-main/dss_cm4/m4generated` → 输出一批已入库的生成文件。
- 对象完整性自查：`for f in mss_main mmw_cli cli_mmwave ...` → `mss_main ✗ 缺失`、`mmw_cli ✗ 缺失`、`cli_mmwave ✓`。
- 重造该清单并完成构建后：`grep -c "Building file:" build-full.log` → 本轮编译 24 个源文件、46 个对象，产出 appimage。

## 边界 / 反例

- 缺对象不必然由此引起：本会话同时还有 SDK 兼容层（`include/objectdetection.h:491`）编译错误。定因必须靠 `git ls-files` 为空 + `.gitignore` 命中两条证据，而不是只看对象缺失。
- 若生成器本身是 Windows 专有脚本（本项目是 `gen_mss_autogen.ps1`），先在 Linux 侧跑等价实现并做产物对拍，再假设清单已正确重造。
