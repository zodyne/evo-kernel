---
id: gitlab-pat-via-web-session-csrf-form
type: lesson
status: validated
scope: global
domain: gitlab
tags: [gitlab, pat, csrf, requests, web-session]
triggers:
  - "自建/内网 GitLab 上要新建 Personal Access Token，但手上没有任何可用凭据（git credential fill 也是空）"
  - "调 POST /api/v4/personal_access_tokens 建 PAT 一直被 400 挡住，想换一条能走通的通道"
  - "用 requests 模拟 GitLab Web 登录/提交表单报 422 或被踢回登录页（失败信号：没带 authenticity_token）"
  - "从 GitLab 页面 HTML 里正则抠 glpat- 值当 token 用，/api/v4/user 返回 id=None（失败信号）"
  - "GitLab 个人访问令牌页提交成功，但不知道新 token 落在响应哪里（JSON 的 new_token）"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a254d9-7f5d-70eb-a131-b3af063af17f
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [gitlab-api-pat-create-scopes-invalid, gitlab-pat-revoke-api-delete-204-vs-web-404, gitlab-api-token-from-git-credential-fill]
---

# 拿不到任何 token 时，用 Web 会话 + CSRF 表单给自建 GitLab 造一个 PAT，token 从响应 JSON 的 `new_token` 取

**主张**
手上完全没有可用 token（`~/.git-credentials`、`~/.netrc`、`~/.ssh/config`、环境变量全空）而必须在自建 GitLab 上要一个 PAT 时，走 Web 通道是最短路径：`GET /users/sign_in` 取 `authenticity_token` → `POST /users/sign_in`（`user[login]` / `user[password]` + CSRF）→ `GET /-/profile/personal_access_tokens` 取表单字段名与 CSRF → `POST /-/profile/personal_access_tokens`，新 token 在**响应的 JSON 字段 `new_token`** 里，不在页面 HTML 里。

**为什么**
Web 表单走的是 "当前登录用户给自己建 token" 这条路径，和 `POST /api/v4/personal_access_tokens` 不是同一套鉴权要求；后者在只有 OAuth Bearer token 时被 400 挡住（见 related 条目），而 Web 表单一次就给出可用的 `glpat-`。CSRF 是硬门槛：页面同时暴露 `<meta name="csrf-token">` 与 `authenticity_token` 字段，缺了就被踢回登录页。

**证据（切片命令 ↔ 结果）**
- 确认没有现成凭据：`rg '<gitlab-host>|55211' ~/.ssh/config ~/.gitconfig ~/.git-credentials ~/.netrc` → `exit=2`、无命中；`env | rg -i 'gitlab|glab|^GL_'` → `none`；`gitlab:401`（`/api/v4/version` 匿名 401）。
- 登录取 CSRF：`GET sign_in 200`（`csrf ok`）→ `POST sign_in 200`，落回站点首页；`GET pat page 200 27848`，页面标题 `个人访问令牌 · 用户设置 · GitLab`，表单字段名为 `personal_access_token[name]` / `[expires_at]` / `[scopes]`，`meta csrf: True`。
- 提交建 PAT：`POST 200 <base>/-/profile/personal_access_tokens len 1056`，body `{"new_token":"glpat-…","active_access_token":…}`；随后 `POST 200 new_token: glpat-… id=5 name=… scopes=['api','read_api','read_user','create_runner',…]`。
- 验收（硬证据）：`curl -H "PRIVATE-TOKEN: $T" /api/v4/user` → `{'id': 3, 'username': 'tangfuqiang', 'state': 'active'}`，同 token 还能列出 `{'id': 10, 'name': 'pi-macbook-2026-12-…'}`。
- 反例：第一版脚本从**返回页 HTML** 里正则抠 `glpat-` 片段当 token，拿去请求得到 `{'id': None, 'username': None, 'name': None, 'state': None}`——token 无效；改成读 JSON `new_token` 后才 200。

**边界 / 反例**
- 表单里的 CSRF 要从**当前页面**取（`meta name="csrf-token"`），跨页复用会失效；每次请求前后都重新取一次最稳。
- 页面 HTML 里出现 `glpat-` 片段不等于那是可用 token（本次抠出来的就是坏的）；判据只有一个：拿它打 `/api/v4/user` 看是不是自己的用户名。
- 该路径要求你知道账号密码；如果 remote 本来就能 push，直接 `git credential fill` 取现成 token 更快（见 related 提案）。
- token 名/过期时间由表单字段 `personal_access_token[name]`、`[expires_at]` 决定，漏填 `name` 会被 422 打回。
