---
id: afm761-ci-stage1-toolchain-free
type: lesson
status: candidate
scope: project:afm761
domain: ci-cd
tags: [afm761, awr2x44p, gitlab-ci, ti-mmwave, toolchain, pytest]
triggers:
  - "给 AFM761 / AWR2x44P 固件仓库接 GitLab CI，第一阶段该放哪些检查"
  - "CI runner 没有 TI mmWave SDK / tiarmclang，流水线卡在固件构建（失败信号）"
  - "设计固件仓库流水线时，想把 TI 工具链构建和 tag 发布一起塞进第一次 CI"
  - "看到 .gitlab-ci.yml 的阶段 1 只跑 pytest / TLV ABI / tag 门禁，想知道为什么不做固件编译"
  - "需要在不装 TI SDK 的开发机或共享 runner 上先建立提交门禁"
created: 2026-10-20
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:1e62fb8a-8bae-4d15-a948-eb97045e594f
last_verified: 2026-10-20
superseded_by: null
schema_version: 1
---

# AFM761 的 CI 阶段 1 只做不依赖 TI 工具链的检查：pytest + TLV ABI + 发布 tag 门禁

## 主张

给 AFM761 / AWR2x44P 这类依赖 TI 工具链的固件仓库接 CI 时，第一段流水线只放不需要 TI SDK / 编译器的门禁（pytest、TLV ABI 校验、发布 tag 规则），把 TI 工具链构建和 tag 发布留到后续；这样共享 runner 或没装 TI 工具链的开发机也能先跑提交门禁。

## 为什么

CI 第一段的价值是尽早反馈。如果它依赖 TI 工具链，普通 runner 会先卡在 SDK/编译器安装上，连 pytest、TLV ABI 这类纯 Python 检查也跑不了。仓库的 `.gitlab-ci.yml` 头注释明确把阶段 1 定义为「检查与发布门禁（不需要 TI 工具链）」，并注明 TI 工具链构建与 tag 发布还没有接入；本次提交也按这个边界落地。

## 证据（切片命令 ↔ 结果）

- `cd /Users/zodyne/Dev/afm761-dev && cat .gitlab-ci.yml` 打出：
  `# AFM761 固件仓库流水线 —— 阶段 1：检查与发布门禁（不需要 TI 工具链）。`
  `# TI 工具链构建与 tag 发布还没有接入；规划、runner 要求、GitLab 侧要手工做的设置见 # awr2…`
- 提交信息：`build: 接入 GitLab CI 阶段 1（测试 + TLV ABI 门禁 + 发布 tag 门禁）`，并写明
  `流水线只在合并请求、main 推送和 fw-v* tag 上触发`。
- 提交结果：`[main fafefe8] … 10 files changed, 659 insertions(+), 3 deletions(-)`，新增文件含
  `.gitlab-ci.yml`、MR 模板、`check_abi.py` + 测试、`CICD.md`、`requirements-test.txt`。
- 推送结果：`To <内网 GitLab>:tangfuqiang/afm761.git  a9ac83c..fafefe8  main -> main`，
  `push exit=0`。
- 提交前也跑过本地链式命令 `tools/check.sh && python3 tools/check_abi.py && python3 -c "import yaml…"`；切片只保留到 pytest 进度行 `[ 94%]`，未给出最终退出码。

## 边界 / 反例

- 本次只观察到「配置落地 + 本地检查命令被调用 + push 成功」，**没有**观察到本地检查的最终退出码，也没有观察到 GitLab 流水线的实际运行结果；不能把 push 成功当成 CI 全绿。
- 切片把 `.gitlab-ci.yml` 的其余内容和具体 job 列表截断了；阶段 1 的完整组成以仓库现状为准，「pytest / TLV ABI / tag 门禁」是切片可见的摘要。
- 头注释说的是 TI 工具链构建/tag 发布「还没有接入」，不是「永远不做」；后续接入时应放到装有 SDK 的 runner 或单独 stage，不要回塞进无工具链的检查段。
- 如果 `tools/check.sh` / `check_abi.py` 本身依赖 TI 头文件或工具链，这个边界不成立，需要先把检查与工具链解耦。

## 失败信号（未来命中即该想起本条）

- 在普通 runner 上跑 CI，第一个 job 就报找不到 `tiarmclang` / `mmwave_sdk`。
- 为了跑单元测试或 ABI 检查，先要求安装数 GB 的 TI SDK。
- 把「push 成功」或「流水线文件已提交」当成「CI 已通过」。
