---
id: gitlab-api-pat-create-scopes-invalid
type: lesson
status: validated
scope: global
domain: gitlab
tags: [gitlab, api, pat, scopes, dead-end]
triggers:
  - "GitLab `POST /api/v4/personal_access_tokens` 返回 400 {\"error\":\"scopes does not have a valid value\"}"
  - "把 scopes 换成 JSON 数组 / 逗号串 / 多个 form 字段后，建 PAT 还是同一句 400（失败信号：错误文案一字不变）"
  - "OAuth password grant 换来的 Bearer token 能 whoami，却建不了 PAT，想继续调请求体格式"
  - "手里只有自己账号的 OAuth token，没有 admin token，却要发一个 PAT 给脚本用"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a254d9-7f5d-70eb-a131-b3af063af17f
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [gitlab-pat-via-web-session-csrf-form, gitlab-api-token-from-git-credential-fill]
---

# 用 OAuth Bearer token 调 `POST /api/v4/personal_access_tokens` 会固定死在 400 `scopes does not have a valid value`——换 scopes 写法是白费轮次

**主张**
拿 OAuth password grant 换来的 `Bearer` token（`scope=api`，`/api/v4/user` 返回自己的账号）去建 PAT，`POST /api/v4/personal_access_tokens` 一律 400 `{"error": "scopes does not have a valid value"}`；把 `scopes` 换成 JSON 数组、单个值、逗号串、多个同名字段、乃至原 token 的完整 scope 集合，错误文案**一字不变**。判据是"错误文案完全不变 ⇒ 不是你参数写错"，该立刻换通道而不是继续调格式。

**为什么**
错误文案是 GitLab 侧对参数值的统一拒绝，而不是对某个具体 scope 名不认（那样文案会点名无效值）。同 token 打 `/api/v4/user` 是 200、能读出 `id: 3 tangfuqiang`，说明鉴权没问题，卡点在"用 OAuth token 走这个端点建 PAT"这条组合上。本次没能在实例上查到参数 schema（`/api/v4/openapi.json` → `http=404`），所以根因未确认；但"改格式无用"这一点已被 5 种写法穷举。

**证据（切片命令 ↔ 结果）**
- 前置：`POST /oauth/token -d grant_type=password -d username=…` → `http_code=200 token_ok len=64 scope=api expires_in=7200 type=Bearer`；`GET /api/v4/user` → `{'id': 3, 'username': 'tangfuqiang', 'state': 'active'}`。
- 建 PAT 尝试 1（JSON body，`scopes` 为 JSON 数组）：`http_code=400 {'error': 'scopes does not have a valid value'}`。
- 尝试 2：`for S in '["api"]' '["api","read_repository"]' '["read_repository","write_repository"]'` → 三种全部 `{"error":"scopes does not have a valid value"}`。
- 尝试 3（form-encoded + `expires_at`）→ 同样报错；尝试 4（`scopes` 写成逗号串）→ 同样报错；尝试 5（把原 token 的完整 scope 集合原样塞进去）→ 同样报错。
- 对照：同一实例的 Web 表单 `POST /-/profile/personal_access_tokens` 一次 200 并给出可用 token（见 related 条目）。

**边界 / 反例**
- 结论只覆盖"OAuth Bearer token 建 PAT"这一组合；用 admin 的 `PRIVATE-TOKEN` 直接调同一端点是否可行，本次没有证据，不要据此断言端点不可用。
- `scopes` 的合法值集合本身没拿到（实例 `openapi.json` 404，`glab` 虽在 `/opt/homebrew/bin/glab` 但本次未用它查 schema）；若将来有人拿到 200，应回头改这条。
- 别把这个 400 读成"token 失效"：同一 token 的 `whoami` 是 200，`401 Unauthorized` 才是失效信号。
