---
id: gitlab-workflow-api-source-filtered
type: lesson
status: candidate
scope: global
domain: ci-cd
tags: [gitlab-ci, workflow-rules, pipeline-source, api, ci-lint]
triggers:
  - "用 GitLab API POST /projects/:id/pipeline 触发流水线，返回 201 但作业全不跑或被过滤"
  - "GitLab CI lint 报 Pipeline filtered out by workflow rules"
  - "本地 yaml.safe_load 通过，GitLab 仍拒绝整条流水线"
  - "发布流水线既要网页手动触发，也要 API 触发"
  - "workflow:rules 里只写了 push / web / tags，没写 api"
created: 2026-10-19
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:3354e129-397a-4ebc-a9fb-2fcb6f477090
last_verified: 2026-10-19
superseded_by: null
schema_version: 1
related: [gitlab-release-version-empty-pipeline-green-no-release]
---

# API 触发的流水线会被 workflow:rules 过滤：显式放行 $CI_PIPELINE_SOURCE == "api" 并用 CI lint 验证

## 主张

用 GitLab API 创建流水线时，`$CI_PIPELINE_SOURCE` 是 `api`，不是 `push`/`web`。如果 `.gitlab-ci.yml` 的 `workflow:rules` 没有为 `api` 留一条匹配规则，整条流水线会被过滤掉，GitLab CI lint 直接报 `Pipeline filtered out by workflow rules`。修复方式是在 `workflow:rules` 里显式放行 api 源，并在推送前用 GitLab 的 CI lint 验证，而不是只跑本地 YAML 解析。

## 为什么

本地 `yaml.safe_load` 只检查语法，不知道 `workflow:rules` 的语义；`workflow:rules` 没有任何匹配时，GitLab 不会创建任何作业。API 触发是独立的 pipeline source，和网页手动触发（`web`）、push、tag 都不同，必须单独列规则。本会话在放行 api 源后，`#50` 流水线以 `来源=api` 成功运行，MR 标题也改成了“接口发起的流水线也认”。

## 证据（会话切片命令 ↔ 结果）

- 过滤失败：
  `lint: 无效 错误: ['Pipeline filtered out by workflow rules.']`。
- 修复后 lint 通过：
  `GitLab lint: 有效 [] []`。
- API 触发的流水线实际跑通：
  `#50 success  560f840 05:58 来源=api 发起人=tangfuqiang 变量={'TRACKER_VERSION': 'v1.0.10'}`，作业包含 `check:locks`、`build:arm`、`test:qemu` 等。
- 同一 MR 的标题更新为：
  `libsuc221：一键发布同时发到公开项目，接口发起的流水线也认`。

## 边界 / 反例

- 除了 `api`，还要按需要放行 `web`、`push`、`schedule`、`merge_request_event`；`workflow:rules` 是白名单，漏一个源就整条流水线不跑。
- GitLab CI lint 只验证你提交的 ref/源组合；lint 通过不代表 API 触发一定能跑，最好用一次真实的 API 触发验证。
- 不要用“流水线 201 Created”当作成功；201 只说明请求被接受，作业列表可能为空。
- 本地 YAML 解析通过是必要条件，不是充分条件；语义问题（workflow 过滤、未知关键字、合并后的 `options: True`）要靠 GitLab lint。
