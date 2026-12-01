---
id: script-move-depth-invalidates-parents-index
type: lesson
status: candidate
scope: global
domain: refactoring
tags: [python, pathlib, parents, repo-root, relocation, silent-failure, cwd]
triggers:
  - "目录重组把 Python 脚本挪到不同层级（如 docs/ → research/doa/）"
  - "脚本用 Path(__file__).resolve().parents[N] 定位仓库根/数据目录（失败信号：N 是按旧布局数出来的）"
  - "搬完在脚本所在目录能跑，从其它 cwd 或换入口就找不到数据（失败信号）"
  - "重组收尾要逐个验收研究/诊断脚本可在任意 cwd 下运行"
created: 2026-10-14
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:9e30478c-b500-4391-adb6-e1474c984972
last_verified: 2026-10-14
superseded_by: null
schema_version: 1
related: [extracted-project-scripts-verify-from-foreign-cwd, bash-source-root-breaks-when-script-moved, relative-path-list-breaks-when-cd-away]
---

# 脚本搬一层深，`parents[N]` 全部静默错位：重组后要重算索引并从外部 cwd 复跑

**主张**：`Path(__file__).resolve().parents[N]` 的每一级索引都等于「脚本自己所在的位置」，把脚本从 `docs/x.py` 搬到 `research/doa/x.py` 后，原来的 `parents[1]`（仓库根）会静默变成 `research/`——不报错，只是所有派生路径（`sys.path`、数据目录、输出目录）指错。做法：重组后逐文件 `rg -c 'parents\['` 审计、按新深度重算索引，验收必须从项目外 cwd 用绝对路径逐个复跑脚本。

**为什么**：索引与目录深度耦合，位置变了代码没有任何编译期/运行期信号；这类脚本多是离线研究脚本，路径指错往往只表现为「找不到数据」或静默空跑，收尾时容易被当成环境问题跳过。只验证「在脚本自己目录里能跑」等于没验证——`parents[N]` 指到哪都可能碰巧能跑。

**证据（切片命令 ↔ 结果）**：

- 搬迁动作：`mv docs/SPC865_COARRAY_DOA.md research/doa/ && mv docs/spc865_ambiguity_sim.py docs/spc865_coarray_stability_sim.py docs/spc865_coarray_study.py … research/doa/`（从一层目录 `docs/` 搬到两层 `research/doa/`）。
- 审计：`rg -c 'parents\[1\]' research/doa/*.py research/forensics/spc865_transient_refutation.py`，命令自注 `=== 改前各文件的 parents[1] 出现次数（应全部为「仓库根」语义）===`；`rg -n 'parents\[|REPO\s*=|Path\(__file__\)|sys\.path' research/` 命中 `research/doa/spc865_fft_vs_coarray_study.py:21:sys.path.insert(0, str(Path(__file__).resolve().parents[1]))`。
- 复验：`for f in research/doa/…; do …; done` → `research/doa/spc865_ambiguity_sim.py OK`、`research/doa/spc865_coarray_stability_sim.py OK` 等逐支通过；收尾验收专门列了 `=== 2) 研究脚本从任意 cwd` 一项。

**边界 / 反例**：

- 把 `parents[N]` 重算成新深度只解决本次搬迁；更稳的是改为「向上搜索仓库标志」（related `extracted-project-scripts-verify-from-foreign-cwd`）。
- 本条是 Python/pathlib；Bash 的 `BASH_SOURCE` 版本见 related `bash-source-root-breaks-when-script-moved`（复制脚本离位导致根漂移，同样是 fail-open 静默）。
- 与 related `relative-path-list-breaks-when-cd-away` 的区别：那条是「清单里存了相对路径、执行时 cwd 变了」；本条是「路径算好了，但 `__file__` 基准的层数变了」。

**失败信号（未来命中即该想起本条）**：

- 脚本搬完在 `research/doa/` 里跑正常，`cd /tmp && python3 <绝对路径>` 就找不到数据/输入目录。
- 文件里 `parents[1]` 旁的注释仍写着「仓库根」，但文件位置已深了一层。
- 重组 diff 里只有目录/路径变化，没有任何 `parents[` 行的变化（失败信号：该改的没改）。
