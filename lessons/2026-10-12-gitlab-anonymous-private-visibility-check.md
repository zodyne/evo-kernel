---
id: gitlab-anonymous-private-visibility-check
type: lesson
status: candidate
scope: global
domain: git
tags: [gitlab, visibility, private, anonymous, api-v4, verification]
triggers:
  - "push 完新仓库后要验收：项目是不是私有的、有没有被公开"
  - "匿名请求 GitLab 项目页返回 302 到 /users/sign_in，想知道这算不算私有证据"
  - "想靠匿名 /api/v4/projects 列表里有没有某项目来判断可见性"
  - "给内网 GitLab 建完库要做一次可见性复核"
created: 2026-10-12
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:a8d0ac1f-cecf-4353-9204-8cb68658420d
last_verified: 2026-10-12
superseded_by: null
schema_version: 1
---

# 验证 GitLab 项目私有性：匿名项目页 302→sign_in 与匿名 API 列表不含它，两个信号一致才判私有

## 主张

不登录直接探测两个口径，一致才判私有：① 项目页匿名请求应返回 `302` 且跳转目标为 `/users/sign_in`；② 匿名 `GET /api/v4/projects?per_page=100` 的结果里不应包含该项目。本会话在新建并 push 完成后用这两个信号确认 `pcf_bundle_v2` 仍为私有。

## 为什么

公开项目匿名访问项目页可直接加载，也会出现在匿名 API 列表里；私有项目两者都不可见。单看一个信号不够：302 也可能由实例整体要求登录导致（此时无法区分公开与私有），列表不含也可能受分页或该实例匿名可见项目较少影响——两个口径互相印证才把结论钉死。

## 证据（会话切片命令 ↔ 结果）

- `curl -s -m 8 -o /dev/null -w '匿名访问项目页 http=%{http_code} -> %{redirect_url}\n' http://<内网>/<ns>/pcf_bundle_v2` → `匿名访问项目页 http=302 -> http://<内网>/users/sign_in`。
- `curl -s -m 8 'http://<内网>/api/v4/projects?per_page=100'`（python 解析计数）→ `匿名可见的项目数 5 | 其中含 pcf_bundle_v2: False`。
- 收尾时又以同一组合复核一次，结论相同（`匿名访问项目页 http=302 -> …/users/sign_in 匿名列表里含 pcf_bundle_v2: False`）。

## 边界 / 反例

- 结论只覆盖探测当时；之后若在网页改了可见性设置就失效，需要重新探测。
- 匿名 API 只能看到公开项目，且受实例配置与分页影响；若要精确到单个项目，可再对项目 API 做匿名请求看是否存在/如何报错。
- 若实例把登录门禁加在所有页面之前，项目页 302 不再能区分公开/私有，应以 API 口径为准。
