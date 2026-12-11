---
id: reuse-audit-local-path-and-target-name-grep
type: lesson
status: validated
scope: global
domain: reuse-assessment
tags: [reusability, hardcoded-paths, rg-audit, tooling, code-atlas]
triggers:
  - "被问『这个工具做完能复用到哪些项目 / 换个仓库还要改什么』，手上只有 README 与设计方案"
  - "方案文档声称架构通用，但怀疑实现被单个目标仓库校死（失败信号：src/ 里出现 docs/target-<name> 这类目标专属引用）"
  - "评估一个内部工具的产品化程度，准备按功能清单/文档章节打分"
  - "接手别人写的分析器，要分清哪些常量是本机环境的、哪些才是算法本身的"
  - "把本机跑通的工具挪到另一台机器/另一个 checkout，想先列出会断的点"
created: 2026-12-01
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a230f1-fdb0-738b-8e01-09574b79da07
last_verified: 2026-12-01
superseded_by: null
schema_version: 1
related: [milestone-status-claims-conflict-in-repo]
---

# 「通用工具能否复用」用一条 rg 定案：搜本机绝对路径 + 唯一目标名 + 产物后缀

## 主张

回答「这套工具完成后能复用到什么程度」时，不要按 README/方案文档里的『通用』表述下结论，先用一条 `rg` 在 `src scripts config`（发布面）里搜三类探针——**本机绝对路径前缀**（`/opt/homebrew`、`/Users/<name>`）、**唯一目标名/目标文档名**（`target-<name>`、仓库名）、**工具链产物后缀**；命中清单本身就是复用性结论的证据面：每一条命中都是一处必须外置化才能真正通用的校准点。

## 证据（切片命令 ↔ 结果）

- `rg -n 'maw0101|Desktop|aarch64|arm-none|a53|r5|radar_demo|/opt/' src scripts nvim config -g '!*example*'`
  → `scripts/run_m0_gates.py:21:NVIM = Path("/opt/homebrew/bin/nvim")`、`scripts/gate_common.py:103: "docs/target-maw0101...`
  （发布路径上的门禁脚本直呼本机 Homebrew 路径，并把某个具体目标的文档名写死在 gate_common 里。）
- `rg -n 'suffix != "\.elf"|LLVM_ROOT =|DEFAULT_EXTRACTOR =|repo_root / "build-a53"|ATLAS_CLANG_DRIVER|/opt/homebrew|P'`
  → 同样命中 `scripts/run_m0_gates.py:21`，外加 `tools/clang-graph/build/CMakeCache.txt`（构建目录里带本机路径）。
- 收窄到核心实现：`rg -n 'LLVM_ROOT|DEFAULT_EXTRACTOR' src/code_atlas/indexer/runner.py`
  → `36:LLVM_ROOT = Path("/opt/homebrew/opt/llvm")`、`37:DEFAULT_EXTRACTOR = ...`
- 真实数据面同向：`sqlite3 /Users/zodyne/Dev/maw0101_1.36/.atlas/facts.db "select repo_root,schema_version,... from meta")`
  → `.../maw0101_1.36|7|1|2026-12-01T06:50:51...|1c62deb06880414eae19114f51a4348f572c8484|[]`
  （索引库自己记着它只服务这一个 repo_root 与这一个 target_head。）
- 会话结论（末条 assistant）：「架构和实现基本是通用的；当前这份代码是一台**为 maw0101 校准过的仪器**，还远达不到『换个仓库就能直接使用』的产品化程度。」

## 为什么

文档描述的是设计意图，`src/`+`scripts/` 描述的是发布物实际能跑的边界。三类探针各打一个维度：绝对路径命中 = 换机器就断；唯一目标名命中 = 换仓库就断（门禁/校验绑死了某个 checkout 的产物）；产物后缀命中 = 换工具链就断。三者都不需要在心里模拟一次迁移，只要把命中行贴出来，结论就从『大概是通用的』变成可复核的清单，也直接给出产品化待办（外置化配置项）。

## 边界 / 反例

- 命中 `tools/.../CMakeCache.txt` 这类构建产物不算实现缺陷，是未被 ignore 的本机文件；判据要看命中落在 `src/`、`scripts/`、`config/` 这些发布面上。
- 绝对路径若已被配置项覆盖（且有默认回退），命中只是默认值，不算硬编码缺陷——要看有没有 `os.environ` / 配置文件分支。
- 本条只解决『列证据』，不解决『该不该改』：是否外置化由产品定位决定。
- 单条 rg 不能替代跑一次换仓库迁移；它给的是先验风险面，不是迁移通过证明。

## 失败信号（未来命中即该想起本条）

- 被问复用时只答『架构是通用的』，没有列出任何具体的硬编码命中行。
- 只读 README/方案文档就判定『可以直接用』（失败信号：文档里写着通用，`src/` 里却有目标专属路径）。
- 复现/迁移失败后才发现门禁脚本引用了本机 Homebrew 路径。
