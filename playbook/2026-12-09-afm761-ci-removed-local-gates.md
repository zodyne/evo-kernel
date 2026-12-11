---
id: afm761-ci-removed-local-gates
type: lesson
status: validated
scope: project:afm761
domain: ci-cd
tags: [afm761, gitlab-ci, local-gate, pre-push, release]
triggers:
  - "在 AFM761 / awr2e44p 仓库里找 .gitlab-ci.yml 或准备修流水线"
  - "AFM761 发版前纠结『等 CI 跑绿』还是直接打 tag 推"
  - "仓库文档还在描述 CI 门禁，但 find .gitlab-ci.yml 零命中（失败信号）"
  - "要确定 AFM761 提交/发版的门禁入口在哪跑"
  - "接手 AFM761 仓库，看到没有 CI 配置就怀疑漏拉分支"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a254de-5db7-772d-bfcf-af95d58ee01d
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [afm761-ci-stage1-toolchain-free, afm761-precommit-local-gate]
---

# AFM761 自 2026-12-08 起没有 GitLab CI：门禁在本地（check.sh + check_abi.py + pre-push / release.sh）

**主张**：在这个仓库里找不到 `.gitlab-ci.yml` 是现状，不是漏拉分支。提交与发版的门禁由本地脚本承担——
`awr2e44p-main/tools/check.sh`（pytest）、`tools/check_abi.py`（TLV ABI）、push 时自动跑的 pre-push 检查、
以及 `tools/workflow/release.sh`（发版门禁）。别去修流水线，也别把「等 CI 跑绿」写进发版计划。

**证据（切片命令 ↔ 结果）**

- 删除动作与暂存状态：
  `git rm -q .gitlab-ci.yml awr2e44p-main/docs/CICD.md && git status --short` →
  `D  .gitlab-ci.yml` … `D  awr2e44p-main/docs/CICD.md`（两个文件都是删除，且已 staged）。
- 对应提交：`[main 8a44ade] ci: 移除 GitLab 流水线，构建与发布改在本地` →
  `14 files changed, 53 insertions(+), 301 deletions(-)`、`delete mode 100644 .gitlab-ci.yml`。
- 事后核实已无流水线文件：`find . -name '.gitlab-ci.yml' -not -path './.git/*'` → 无输出；
  `git status --short` 只剩两个 untracked 的 txt/bin。
- 残留引用只剩「已移除」的说明：`git grep -n -i -E "CICD|gitlab-ci"` →
  `./awr2e44p-main/docs/已知问题与待办.md:250:| 无 CI 流水线（2026-12-08 移除） | 中心仓库主机没有 SDK/构建环境；check.sh、check_abi.py、build-docke…`
  以及 `docs/RELEASE-v1.4.0.md` / `README.md` 里「仓库不再配置 CI 流水线」的表述。
- 工作流文档已同步：`WORKFLOW.md` 首段 →
  `状态：2026-11-04 起改为共享中心仓库；2026-12-08 移除 GitLab CI（中心仓库主机没有 SDK/构建环境），门禁改在本地跑。`
- 本地门禁确实在跑：同会话 `nohup awr2e44p-main/tools/check.sh > /tmp/afm761-check.log 2>&1 &` 轮询到 pytest 进度；
  随后 `git push origin main` 的输出里出现 `check: PASS`，再接 `d2cf7d6..8a44ade main -> main`。
  一次完整 check 的耗时量级见同批 push 输出：`509 passed, 3 xfailed, 36 subtests passed in 70.33s (0:01:10)`。
- 发版脚本本身可用：`bash -n tools/workflow/release.sh` → `release.sh syntax OK`。

**为什么**：流水线文件在、但宿主没有构建环境时，tag 流水线只会产出永远不绿的作业；而 `check.sh` / `check_abi.py`
是纯本地可跑的检查，放在 pre-push 与 `release.sh` 里，反馈更早、也不需要中心仓库那台机器具备工具链。
删掉 CI 配置后还必须同步所有指向它的文案（WORKFLOW / CONTRIBUTING / README / MR 模板 / 已知问题），
否则下一个人会按文档去找一条不存在的流水线。

**边界 / 反例**

- 「中心仓库主机没有 SDK/构建环境」这条理由来自提交信息与 `WORKFLOW.md`，是**人写的归因**；切片里没有一条
  真实的红色流水线作证据，本次也没有观察到 CI 实际运行。能硬证的是「配置被删、本地门禁在跑、push 时 PASS」。
- 本条记录的是 2026-12-08 的**移除**；`afm761-ci-stage1-toolchain-free` 描述的是 2026-10-20「CI 只做无工具链检查」
  的状态。两者不能同时当现状——引用旧条目时要先看日期。
- 独立取证：`.gitlab-ci.yml` 被删不等于「没有别处再触发流水线」（如仓库外的手工 pipeline / schedule），
  切片只覆盖本仓工作树与 `git grep`。

**失败信号（未来命中即该想起本条）**

- 花时间恢复 / 重写 `.gitlab-ci.yml`，或等一条不会出现的流水线。
- 报告里写「等 CI 通过后再发版」。
- 在 `WORKFLOW.md` / `CONTRIBUTING.md` 里再次看到「CI 门禁」字样却没人改。
- 看到 `.gitlab-ci.yml` 出现在别人的分支/归档里，就以为当前 main 也有。
