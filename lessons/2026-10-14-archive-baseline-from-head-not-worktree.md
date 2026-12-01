---
id: archive-baseline-from-head-not-worktree
type: lesson
status: candidate
scope: global
domain: git
tags: [archive, baseline, uncommitted, head, git-show, workspace-residue, relocation]
triggers:
  - "把旧实现/参考实现/基线脚本搬进 archive/ 归档，作为以后对拍或移植的基准"
  - "要归档的是 git 跟踪文件，而工作区里那份可能带过未提交的实验性修改（失败信号：归档前没和 HEAD 对账）"
  - "归档后发现基线里的参数/循环上界与 git 历史版本不一致（失败信号）"
  - "搬迁时要同时决定：工作区里的未提交改动哪些算基线、哪些只是实验残渣"
created: 2026-10-14
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:9e30478c-b500-4391-adb6-e1474c984972
last_verified: 2026-10-14
superseded_by: null
schema_version: 1
related: [2026-07-27-git-mv-bulk-verify-byte-identical-renames, dirty-worktree-port-baseline-must-pin-uncommitted-state, spc865-top-level-shadow-copies]
---

# 归档「基线」必须取 git HEAD 的内容，工作区里的未提交副本要隔离另存

**主张**：把 git 跟踪的旧实现/参考脚本搬进 `archive/` 当基线时，不能直接搬工作区里的那份——它可能夹带未提交的实验性修改。归档前对 `git show HEAD:<path>` 与工作区内容做对账；若不同，用 `git show HEAD:<path>` 恢复归档件，把工作区改动版改名成 `*-workspace-copy` 放进 `workspace-residue/` 单独标注。

**为什么**：`archive/` 的语义是「冻结的参照物」。工作区里的未提交修改没有版本标记、没有来历，混进归档后基线就不可信——将来拿它对拍或移植时，分不清差异是移植漂移还是归档源本身早被改过。而在「顶层脚本 vs 子目录脚本有一份影子拷贝」的仓库里（related `spc865-top-level-shadow-copies`），工作区那份恰恰最容易被历史实验改花。

**证据（切片命令 ↔ 结果）**：

- 发现归档件异常：`rg -n 'for i = ' archive/matlab-baseline/matlab/awr294x_spc865_v1.m` → `104:for i = 20`（另有 `264:for i = 2:length(cfar_ranges)`）。
- 处置命令以 `mv archive/matlab-baseline/matlab/awr294x_spc865_v1.m archive/matlab-baseline/workspace-residue/awr294x_spc865_v1.workspace-copy.m && git show HEAD:aw…` 开头（切片在此截断）。
- 恢复结果：`=== 恢复后 === 104:for i = 1`，紧随其后 `264:for i = 2:length(cfar_ranges)`；`file archive/matlab-baseline/matlab/awr294x_spc865_v1.m` 报 `Unicode text`。
- 对照语义：HEAD 版循环 `for i = 1`，工作区副本 `for i = 20`——直接归档工作区副本等于把带实验参数的版本当基线。

**边界 / 反例**：

- 工作区改动是**有意的基线修订**时，应先 commit（或把改动写进归档说明）再归档，而不是一律回退 HEAD。
- 本条管「归档内容取哪一份」；搬迁是否夹带内容改动用 related `2026-07-27-git-mv-bulk-verify-byte-identical-renames` 的 rename 100% 检查配合。
- 跨仓搬入的未提交状态要用逐文件 sha256 钉住（related `dirty-worktree-port-baseline-must-pin-uncommitted-state`）；本条是**仓内归档**场景，不涉及跨仓基线清单。

**失败信号（未来命中即该想起本条）**：

- `archive/` 里的文件与 `git show HEAD:<path>` 不一致，而归档记录里没说为什么。
- 基线脚本里出现实验期参数（如帧循环上界 20），与历史版本对不上。
- `git status` 里同一逻辑文件同时出现「已删除的跟踪路径」和「未跟踪的归档副本」。
