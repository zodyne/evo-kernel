---
id: gitlab-public-releases-anonymous-readable
type: lesson
status: candidate
scope: global
domain: gitlab
tags: [gitlab, release, package-registry, anonymous, public-project, verification]
triggers:
  - "准备把内部二进制发到公开 GitLab 项目，想确认匿名能不能下载"
  - "匿名 curl Release API 或附件返回 200（失败信号：以为要登录才能读）"
  - "公开项目的包列表匿名可见，担心里面有内部产物"
  - "发布后要做一次无凭据验收"
  - "要判断 Release 附件是公开还是仅成员可读"
created: 2026-10-19
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:3354e129-397a-4ebc-a9fb-2fcb6f477090
last_verified: 2026-10-19
superseded_by: null
schema_version: 1
related: [gitlab-public-project-hide-repo-not-releases, gitlab-anonymous-private-visibility-check]
---

# GitLab 公开项目的 Release API 与附件默认匿名可读：发布前用无凭据请求实测

## 主张

GitLab 项目设为 `public` 后，Release API 和 Release 附件默认对匿名用户开放，不需要 `PRIVATE-TOKEN`。本会话里匿名请求 Release 返回 200，测试项目的附件匿名下载也返回 200。因此“发布到公开项目”不等于“只给登录用户看”；发布前要用不带任何凭据的请求实测，而不是假设需要登录。

## 为什么

公开项目的 `visibility=public` 会放开 Releases 的读权限（具体项目功能可单独关，但本会话默认是 enabled）。Package Registry 是否匿名可读取决于项目功能设置，本条不把它作为结论；需要时单独用无凭据请求验证。脚本/CI 里通常带着 token，容易把“我带着 token 能读”误当成“匿名不能读”。只有去掉 token 的同一请求才能暴露真实暴露面。

## 证据（会话切片命令 ↔ 结果）

- 实例匿名可见项目：
  `不带任何凭据 ... 匿名可见项目数: 5`；其中一个公开项目的 `匿名读发布 API: HTTP 200`。
- 新建 public 测试项目后匿名读 Release：
  `建项目: 201 (167, 'tangfuqiang/ucm221-release', 'public') ... --- 匿名（不带任何凭据）--- 读 Release: 200 | 附件...`。
- 匿名下载源码归档：
  `匿名下载公开页上的“源代码(zip)”（标签 v1.1.0）... HTTP 200，753 字节`。
- 匿名下载 Release 附件：
  `include.tar.gz HTTP 200 14390`，`libSPX_ALG.so HTTP 200 158768`。

## 边界 / 反例

- 私有项目的同一请求会返回 404 或 302，不会返回 200；不要把公开项目的结论套到私有项目。
- “匿名包列表返回 0”只说明包仓库为空，不能证明包仓库匿名可读；包仓库的读权限要单独看 HTTP 状态/项目功能设置。
- 项目功能可以单独关闭（`releases_access_level` / `package_registry_access_level`），但本会话默认是 enabled；发布前应以实际状态为准。
- 改过可见性/项目功能后要重新跑匿名验收，旧结论会失效。
