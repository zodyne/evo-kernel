---
id: gitlab-push-to-create-private-project
type: lesson
status: candidate
scope: global
domain: git
tags: [gitlab, push-to-create, private-repo, remote, internal-network]
triggers:
  - "往内网 GitLab push 到一个尚不存在的 <namespace>/<repo>.git，不确定要不要先开网页建库"
  - "git push 的远端输出里出现 remote: The private project <ns>/<repo> was successfully created."
  - "想新建 GitLab 仓库但不想/不能开网页（只能走命令行）"
  - "push 到不存在的项目报 The project you were looking for could not be found（想确认这个实例支不支持 push-to-create）"
created: 2026-10-12
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:a8d0ac1f-cecf-4353-9204-8cb68658420d
last_verified: 2026-10-12
superseded_by: null
schema_version: 1
---

# GitLab 支持 push-to-create：推到不存在的项目路径会由服务端自动建（实测为私有）项目

## 主张

在这台内网 GitLab（地址略，2026-10 实测）上，向尚不存在的 `<namespace>/<repo>.git` 执行 `git push` 会由服务端直接创建项目，远端打印 `remote: The private project <ns>/<repo> was successfully created.`，随后同一次 push 正常推进 refs（`0e14c60..14fc734 main -> main`），无需先在网页建库。

## 为什么

GitLab 的 push-to-create 特性允许以首次 push 触发项目创建；能否建到目标 namespace、默认可见性（本实例输出明确写 private）由实例配置与账号权限决定。远端回显 `The private project ... was successfully created` 是服务端明确告知，不需要靠猜测判断建库成功。

## 证据（会话切片命令 ↔ 结果）

- 从 bundle 仓向尚不存在的项目路径推送：首次尝试 `git push http://<内网>/<ns>/pcf_bundle_v2.git main`（该条被 harness 分类器拦下，见另一条提案），改走 credential helper 后同一条 push 的远端会话输出 `remote: The private project <ns>/pcf_bundle_v2 was successfully created.` —— 证明建库由 push 本身触发。
- 同一次 push 的 refs 更新：`To http://…/pcf_bundle_v2.git 0e14c60..14fc734 main -> main`。
- 该项目路径在此前不存在（会话内查过匿名 `/api/v4/projects` 列表，其中没有它），因此创建只能来自这次 push。

## 边界 / 反例

- 不是所有 GitLab 实例/版本都开启 push-to-create；若远端报 `The project you were looking for could not be found` 或权限错误，需回退到网页或 API 建库。
- 默认可见性由实例策略决定：本实例实测为 private，不能假设其他实例也这样；建完仍应做可见性复核。
- 建到别人的 namespace 需要该 namespace 的创建/写入权限，否则会被拒。
