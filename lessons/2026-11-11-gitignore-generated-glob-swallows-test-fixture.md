---
id: gitignore-generated-glob-swallows-test-fixture
type: lesson
status: candidate
scope: project:afm761-dev
domain: git
tags: [gitignore, npz, fixture, golden-vectors, check-ignore, fresh-clone]
triggers:
  - "把生成出来的 .npz 对拍基准/夹具放进 tests/data，准备随仓库分发"
  - "文件明明在 tests/data 下、git status 也干净，但要确认它会不会被提交"
  - "仓库根 .gitignore 里有 `*.npz` / `*.npy` 这类按扩展名全仓忽略的生成物规则"
  - "fresh clone 后 tests/data 下没有该夹具、测试读不到向量（失败信号）"
  - "`git check-ignore -v <夹具路径>` 命中 `*.npz`（失败信号：夹具在库外）"
created: 2026-11-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:d756f352-d728-4169-832a-a38a877e91f5
last_verified: 2026-11-11
superseded_by: null
schema_version: 1
related: [git-check-ignore-before-committing-sensitive-notes, gitignored-generated-source-list-fresh-clone-build]
---

# `*.npz` 这类全仓生成物忽略规则会把 tests/data 下的对拍夹具一起吞掉

**主张**：在 afm761-dev 里把导出的对拍基线 `awr2e44p-main/tests/data/ccm_pair_vectors.npz` 放好之后，仓库根 `.gitignore` 第 13 行的裸 `*.npz` 会把它判为忽略——文件在盘上、目录也在，但不会被提交。判断依据不是 `git status`（它不会报「该提交却没有」），而是对目标路径跑 `git check-ignore -v`：输出直接给出规则文件、行号和 pattern。

**为什么**：忽略规则按路径通配匹配，不区分「生成物」和「手工下发、必须随仓库分发的回归夹具」。该仓库原本用 `mmwave_debug_*.jsonl`、`mmwave_capture_*.npz` 这类带前缀的规则排除采集产物，后来补了一条裸 `*.npz` 兜底，于是任何新目录下的 `.npz` 都被算进「Local captures and generated data」。夹具在本地可见、测试本地能跑，所以只有 fresh clone 或 `check-ignore` 才会暴露。

**证据（切片命令 ↔ 结果）**：
- 诊断：`git check-ignore -v awr2e44p-main/tests/data/ccm_pair_vectors.npz; ls -la awr2e44p-main/tests/data/` → `.gitignore:13:*.npz	awr2e44p-main/tests/data/ccm_pair_vectors.npz`，同时 `ls` 显示该目录里确有这个文件（`total 56 … Nov 10 17`）。
- 规则上下文：`sed -n 10,15p .gitignore` → `# Local captures and generated data` / `mmwave_debug_*.jsonl` / `mmwave_capture_*.npz` / `*.npz` / `*.npy` / `*.csv`——裸 `*.npz` 与带前缀的采集规则并列在同一段。
- 修正动作：`python3 - <<'EOF' … assert s.count("\n*.npz\n") == 1 …` → 随后的 `git status --short` 出现 ` M .gitignore`（先断言该规则在全文件里只出现一次，再脚本化改写，避免多匹配/无匹配静默改错）。
- 同一条链上第一版无断言的改写先抛了 `Traceback (most recent c…`（切片把异常截断在头部，未保留异常类型与行号）；本条不据此断言失败原因，只把它当作「脚本化改 .gitignore 前先断言原文唯一」的旁证。

**边界 / 反例**：
- 切片没有保留修正后的 `.gitignore` 正文，也没有跑 `git ls-files awr2e44p-main/tests/data`；本条证明的是「被 `*.npz` 忽略」这一诊断与「需要给该路径开例外」这一结论，例外规则的最终写法要回读仓库确认。
- 例外必须排在 `*.npz` **之后**才生效（git 取最后一条匹配的规则）；已跟踪文件不受新 ignore 规则影响，所以这条只对尚未 `git add` 的夹具起作用。
- 不是所有 `.npz` 都该入库：本条只针对 `tests/` 下、体积受控、测试运行必需的夹具；采集原始数据和中间缓存仍应被忽略。

**失败信号**：
- 刚导出的 `tests/data/*.npz` 在 `git status --short` 里根本不出现，于是被当成「已经就位」。
- 收尾报告写「夹具已落库」，但没人跑过 `git check-ignore -v` 或 `git ls-files` 核对。
- 换机器/CI 上跑同一条测试，夹具路径不存在。
