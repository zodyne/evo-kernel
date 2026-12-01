---
id: bulk-path-rewrite-overgeneralization-audit
type: lesson
status: candidate
scope: global
domain: refactoring
tags: [batch-rewrite, sed, path-reference, overgeneralization, independent-audit, repo-reorg]
triggers:
  - "目录重组后用脚本/sed 把旧路径前缀批量替换成新路径前缀"
  - "一条『旧前缀 → 新前缀』规则命中行数远超预期，或旧目录名在多种语义的路径里出现（失败信号）"
  - "改完引用后，文档里某些路径看着像新位置、其实挂到了语义不对的目录（失败信号）"
  - "大规模引用改写收尾，要证明没有把不该改的路径一起改掉"
  - "编译/pytest 全绿，但你无法逐条说出每条改写规则的命中行都改对了"
created: 2026-10-14
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:9e30478c-b500-4391-adb6-e1474c984972
last_verified: 2026-10-14
superseded_by: null
schema_version: 1
related: [docs-code-path-refs-existence-scan, cast-auto-rewrite-pollutes-comments-audit-diff, 2026-07-27-git-mv-bulk-verify-byte-identical-renames]
---

# 批量路径前缀改写会过度泛化：规则要锚定完整路径，改完逐条审计 diff

**主张**：目录重组后的引用改写，不能只写一条宽泛的「旧前缀 → 新前缀」全局替换；同一旧前缀出现在语义不同的路径里时，规则会把不该改的引用一起改掉，且不会报错。本会话的 repath 脚本用规则 `MatlabSpc865/data/` → `data/上位机打印数据/`，把 4 个 `.bin` 引用改挂到了错误目录（独立审计发现，定级 minor）。做法：规则锚定到完整路径 token（含数据集全名、闭合反引号），逐规则核对命中行数，改完把 diff 按规则分组交给独立审计复查。

**为什么**：文档里的数据路径引用不属于任何测试/编译覆盖面——改错了 `pytest` 照样绿。前缀替换的隐含假设是「旧前缀只出现在一类路径里」，一旦同一目录名在别处以另一语义复用（如 `data/` 既是上游机打印数据目录、又指数据根的一部分），隐含假设就破了，而 sed 不会提示。唯一的发现渠道是「按规则逐条看 diff」，脚本作者自查容易漏，独立审计更可靠。

**证据（切片命令 ↔ 结果）**：

- 改写执行：`python3 /tmp/spc865_repath.py` → 逐文件命中行数 `16 行 README.md`、`11 行 docs/SPC865_DATA_FORENSICS.md`、`4 行 docs/SPC865_PYTHON_ARCHITECTURE.md`、`19 行 research/doa/…`。
- 独立审计（读审计工作流 JSON）→ `### 审计发现（5 视角）  -- 5 条 --  [minor] DATA_FORENSICS.md 被规则 `MatlabSpc865/data/`→`data/上位机打印数据/` 过度泛化：4 个 .bin 被改写后挂到了错误…`（切片在第一条后截断）。
- 修法（锚定完整数据集名 + 闭合反引号）：`sed -i '' 's|`20251009_865单板暗箱角反AD数据采集/`|`data/20251009_865单板暗箱角反AD数据采集/`|g' docs/SPC865_DATA_FORENSICS.md` → `72:| `data/20251009_865单板暗箱角反AD数据采集/` | 7 | 209 716 000 | 100 | 1 468 012 000 | plain / plain |`。
- 对照：`git diff docs/SPC865_DATA_FORENSICS.md | rg '^[+-]' | rg -v '^(\+\+\+|---)'` 把被改坏的行摊开（如 `-| `MatlabSpc865/20260610/{100M,176M,300M重测,400M重测,500M,50M测人,550M}/` | 42 | …`）。

**边界 / 反例**：

- 「引用存在性扫描」（related `docs-code-path-refs-existence-scan`）只能抓指向不存在路径的引用；本条的事故是引用被挂到了一个可能存在但语义不对的目录，存在性检查不报错——两者互补而非替代。
- 纯 rename（内容零改）用 git rename 100% 一致检查（related `2026-07-27-git-mv-bulk-verify-byte-identical-renames`）；本条针对的是**有意改内容**的引用重写，那条检查不适用。
- 逐规则统计命中数是自查手段，不能替代独立审计：本次错误正是脚本作者跑完没发现、由另一条审计通道抓出的。

**失败信号（未来命中即该想起本条）**：

- 一条前缀替换规则的命中行数远超你预期的文件数。
- diff 里出现「看起来是新路径、但目标目录语义不对」的行（数据表被挂到别的批次目录下）。
- 全量测试/入口自检全绿，但你说不出每条改写规则的命中行都改对了。
