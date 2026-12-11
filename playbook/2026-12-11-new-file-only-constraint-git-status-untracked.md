---
id: new-file-only-constraint-git-status-untracked
type: lesson
status: validated
scope: global
domain: git
tags: [git, git-status, 交付验收, 约束验证, 只新增文件]
triggers:
  - "任务约束是『只新增这几个文件，不要改现有文件』，收尾需要可机械复查的证据"
  - "路径限定的 git status --short 里出现 M 而不是 ??（失败信号，改到了已跟踪文件）"
  - "汇报『本次只新增 X/Y/Z』但手上只有整仓 git status 的一屏文本，没按路径过滤"
  - "多 agent 并行改同一仓库，要证明自己没越界改动别人的文件"
created: 2026-12-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23566-5326-774c-89d3-42058dabc0ca
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [baseline-dirty-scan-must-scope-to-reviewed-paths, readonly-verify-tmp-variant-git-status-proof]
---

# 用「路径限定 + 状态码全是 `??`」证明「只新增文件、没碰现有文件」，别贴整仓 status

**主张**
约束是「只允许新增 A/B/C，不许修改现有文件」时，验收门禁写成一条路径限定的 `git status --short -- A B C`，判据是**每一行都以 `??` 开头**（未跟踪 = 纯新增）。任何 `M`/`A `/`R` 都说明动到了已跟踪文件，约束破了。本次三行全部 `??`，与「仅新增 session.py / test_session_recording.py / session_benchmark.py」的声明一致。

**为什么**
整仓 `git status` 是脏的（并行会话、别的目录的实验残渣都会出现），把整仓输出贴出来既证明不了约束也没法被复查；而路径限定的短格式输出把「这次交付的文件」与「它们相对索引的状态」压成几行可核对的文本，`??` 与 `M` 的区别正好对应「新增」与「修改已跟踪文件」这条约束的两侧。它比口头声明强，比 `git diff` 直接（新增文件在 `git diff` 里根本不出现）。

**证据（切片命令 ↔ 结果）**
- `git status --short -- mmwave_viewer/protocol/session.py tests/test_session_recording.py tools/session_benchmark.py` → `?? mmwave_viewer/protocol/session.py` / `?? tests/test_session_recording.py` / `?? tools/session_benchmark.py`（三条全为 `??`）。
- 对应任务约束（首条 user）：「实现代码，限定新增 mmwave_viewer/protocol/session.py 和 tests/test_session_recording.py，可新增 tools/session_benchmark.py；不要改现有文件」。
- 末条 assistant 的交付声明也只列这三个文件，二者一致。

**边界 / 反例**
- `??` 只说明「未跟踪」，不说明「没被改过」：一个文件被新建后又反复改，仍然是 `??`；要谈改动面得看内容。
- 若文件已经 `git add` 过，新增文件会显示 `A `（索引列），此时判据要改成「索引列为 A 且工作树列为空格」，别把 `A` 一律当违规。
- `.gitignore` 命中的新增文件在 `git status` 里完全不出现 → 全绿也可能是「被忽略所以看不见」（参见 `gitignore-generated-glob-swallows-test-fixture`）。
- 路径必须显式列出交付集；用 `git status --short <dir>/` 会把该目录下别人的未跟踪文件也扫进来，反而不可判。
- 这一步只证明「版本控制视角下相对索引的状态」，不证明运行期无副作用（写缓存、生成产物）。

**失败信号（未来命中即该想本条）**
- 交付说明写「只新增了三个文件」，附的证据却是整仓 `git status` 或 `git diff --stat`（后者对未跟踪文件为空）。
- 路径限定 status 里冒出 `M ` 一行，交付前没发现。
- 约束被违反却只能靠人工 diff 目视发现，没有一行可复跑的命令。
