---
id: gitlab-public-project-hide-repo-not-releases
type: lesson
status: candidate
scope: global
domain: gitlab
tags: [gitlab, project-features, visibility, repository, builds, release]
triggers:
  - "GitLab 公开项目只想发 Release 二进制，不想暴露源码或 README"
  - "PUT repository_access_level=private 返回 400 cannot have higher visibility than ..."
  - "公开项目的 Release 页出现 Source code (zip/tar.gz)，想关掉"
  - "改了 repository 可见性但匿名还能看到源码归档"
  - "要同时保留 Release 附件公开、只把仓库设为私有"
created: 2026-10-19
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:3354e129-397a-4ebc-a9fb-2fcb6f477090
last_verified: 2026-10-19
superseded_by: null
schema_version: 1
related: [gitlab-public-releases-anonymous-readable]
---

# 公开 GitLab 项目只发二进制：把 repository_access_level 设为 private，且必须与 builds_access_level 同一次 PUT

## 主张

公开项目要做到“Release 附件可匿名下载、仓库源码不可见”，要把 `repository_access_level` 设为 `private`；单改这一项会被 400 拒绝，因为 `builds_access_level` 不能比仓库更可见。必须在同一次 `PUT /projects/:id` 里同时把 `builds_access_level` 也设为 `private`，请求才返回 200。

## 为什么

GitLab 把“仓库可见性”和“构建/作业可见性”作为一组关联的项目功能：构建日志/产物可能包含源码，所以 `builds_access_level` 的可见级别不能高于 `repository_access_level`。只降仓库时，GitLab 用 400 拒绝并明确指向 `project_feature.builds_access_level`。两者一起降下来后，仓库和构建对匿名用户隐藏，而 `releases_access_level` 仍保持 `enabled`（Release 功能没有被一起关掉）。

## 证据（会话切片命令 ↔ 结果）

- 改之前，公开项目的源码归档对匿名用户可下：
  `匿名下载公开页上的“源代码(zip)”（标签 v1.1.0）... HTTP 200，753 字节`。
- 单改仓库可见性失败：
  `PUT repository_access_level private -> 400 b'{"message":{"project_feature.builds_access_level":["cannot have higher visi...`。
- 两项一起改成功：
  `PUT ['builds_access_level', 'repository_access_level'] -> 200`；
  状态显示 `{'visibility': 'public', 'repository_access_level': 'private', 'releases_access_level': 'enabled', 'package_regist...`。
- 改完后匿名看项目页：
  `HTTP 200，46103 字节`，`页面里有 README 正文（UCM221 产品发布）: 否`。

## 边界 / 反例

- 这条隐藏的是仓库/README/源码归档，不是 Release 附件；状态里 `releases_access_level` 仍是 `enabled`，但附件是否匿名可读要单独验证。
- 如果你需要仓库本身公开（例如开源），不要用这条；应改用独立的公开镜像项目，只放发布说明和附件。
- 400 的具体文案可能随 GitLab 版本变化，但“builds 不能比 repository 更可见”这个依赖关系是判据。
- 改完要重新做一次匿名验收；不要只看 API 返回 200 就宣布源码已隐藏。
