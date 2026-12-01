---
id: gitlab-private-project-api-404-not-missing
type: lesson
status: candidate
scope: global
domain: gitlab
tags: [gitlab, api-v4, 404, private-project, authentication, diagnosis]
triggers:
  - "curl GitLab /api/v4/projects/<path> 返回 404，准备判定项目不存在或路径写错"
  - "私有项目用 PRIVATE-TOKEN 再请求同一路径却返回 200（失败信号：把 404 当成不存在）"
  - "内网 GitLab 找 tracker/发布仓库，匿名 API 404 但网页登录后能打开"
  - "给脚本加项目存在性检查，手上只有匿名 404 一个信号"
created: 2026-10-19
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:3354e129-397a-4ebc-a9fb-2fcb6f477090
last_verified: 2026-10-19
superseded_by: null
schema_version: 1
related: [gitlab-anonymous-private-visibility-check]
---

# GitLab 私有项目 API 返回 404 不等于项目不存在：带 PRIVATE-TOKEN 重试同一路径

## 主张

GitLab 对未认证（或无权限）的私有项目 API 请求返回 `404`，而不是 `403`。因此 `/api/v4/projects/<path>` 的 404 不能单独证明项目不存在或路径写错；用同一路径加 `PRIVATE-TOKEN` 重试，本会话从 `404` 变成 `200` 并拿到项目 id 与 `path_with_namespace`。

## 为什么

GitLab 对私有项目隐藏“存在性”：如果返回 403，就等于告诉未授权者这个 namespace/repo 确实存在。404 是刻意的模糊响应，和路径拼错、项目真的被删返回同一个状态码。所以 404 只是一个“当前凭据看不到”的信号，不是存在性判据。

## 证据（会话切片命令 ↔ 结果）

- 匿名请求：
  `GET http://<lan-ip>:55211/api/v4/projects/dpif%2Fradar-data-group%2Fucm221_track` → `code=404`。
- 同一路径带凭据（从 `git credential fill` 取 token，未打印）：
  `auth=PRIVATE-TOKEN project code=200 {'id': 111, 'path_with_namespace': 'dpif/radar-data-group/ucm221_track' ...}`。
- 随后该项目的 releases API 也返回 200，并能列出 `v1.0.0`…`v1.1.1` 等 tag，证明项目真实存在且可读。

## 边界 / 反例

- 404 仍然可能是真不存在、namespace 写错或 `%2F` 编码不对；先确认路径编码，再用有权限的凭据重试。
- 带 token 但权限不足时也可能继续 404；以 `200` + `id`/`path_with_namespace` 为准，不要以“token 已设置”为准。
- 不要用匿名 `/api/v4/projects` 列表判断私有项目存在：该列表只包含匿名可见的公开项目（本会话只看到 5 个）。
- 这条只解释“404 不证明不存在”；如果带凭据后仍是 404，再按真实缺失处理。
