---
id: gitlab-release-version-empty-pipeline-green-no-release
type: lesson
status: candidate
scope: global
domain: ci-cd
tags: [gitlab-ci, release, pipeline-variables, verification, packaging]
triggers:
  - "流水线全绿（含 package 作业）就准备宣布某个版本已发布"
  - "发布 CI 由 RELEASE_VERSION 这类发布号变量门控，这次把它留空跑了一遍"
  - "查 releases / 标签列表是空的，但所有作业状态都是 success（失败信号：空变量走了不发布分支）"
  - "要在发布仓库验证变体包，但不想真的打 tag 或出 Release"
  - "验收一次发布，只有流水线 id 和作业列表可看"
created: 2026-10-19
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:ae011979-009b-4e91-ad79-3bf796ca0e35
last_verified: 2026-10-19
superseded_by: null
schema_version: 1
related: [bytes-exact-oracle-gate-for-pipeline-port]
---

# 发布号变量留空时，流水线照样全绿但不产 Release：验收发布要查 releases，不是查作业状态

**主张**
当发布链路由「发布号」变量门控（本例是 GitLab CI 的 `RELEASE_VERSION`）时，把该变量置为空串 `''` 会让整条流水线走「不发布」分支：`check:locks` / `build:arm` / `test:qemu` / `package` 全部 success，但既不建 Release 也不打标签。因此「发布成功」的判据必须是 `releases` / 标签 / 包产物，而不是流水线或作业的 success。

**为什么**
空串是一个合法、无报错的输入，它命中的是「只验证、不发布」这条正常分支，所以没有任何红灯。看过作业列表就宣布"已发布"，等于用构建成功代替了发布成功——两者的验收口径不同。

**证据（本会话命令 ↔ 结果，切片）**
- 触发流水线时显式看到变量为空：`#85  TRACKER_VERSION=v1.0.12-beta  RELEASE_VERSION=''`（同分支已有 `[(84, 'push', 'running'), (83, 'push', 'success')]`）。
- 该流水线全绿：`== 流水线 #85  success   check:locks success   build:arm success   test:qemu success   package success`。
- 会话末条 assistant 结论：「在 !13 的分支上用 `v1.0.12-beta` 跑了一遍流水线，没填发布号，所以没有产生 Release」；同一轮验收还给出了构建 `libSPX_ALG.so` 编过、ABI 与基线一致、QEMU 回放过滤侧与基线完全一致。
- 该项目的 release 状态是可直接查的独立事实源：`== xuxiaoce/ucm221  pipelines 0  releases []  tags ['v1.0.2']  packages [...]`。

**边界 / 反例**
- 这条针对「空值 = 不发布」这种约定；若某些项目把空值解释为「用提交 sha / 默认版本」，同样的现象就不是"没发"，必须去看流水线脚本里该变量的展开处再下结论。
- 流水线绿仍然有意义（说明构建/回放门禁通过），本条只否定它作为"已发布"的证据，不否定它作为"可发布"的证据。
- 反向坑：填了发布号但作业被 manual 卡住（本切片里出现过 `pipeline 73 manual`），此时同样不产 Release，且状态是 manual 而非 success。
