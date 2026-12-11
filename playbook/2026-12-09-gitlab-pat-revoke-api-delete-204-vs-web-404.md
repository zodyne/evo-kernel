---
id: gitlab-pat-revoke-api-delete-204-vs-web-404
type: lesson
status: validated
scope: global
domain: gitlab
tags: [gitlab, pat, revoke, api, cleanup]
triggers:
  - "GitLab 上建了多个 PAT 要清理，Web 端删除返回 404 HTML 页面"
  - "想确认某个 PAT 到底吊销掉没有（失败信号：DELETE 返回 404 或跳转页面，没有 204）"
  - "手里只有 PAT 本身、没有 admin token，要吊销自己名下的多余令牌"
  - "造 token 的脚本跑完后收尾：删临时 token、核对剩余列表"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a254d9-7f5d-70eb-a131-b3af063af17f
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [gitlab-pat-via-web-session-csrf-form, gitlab-api-pat-create-scopes-invalid]
---

# 吊销自己的 PAT 用 `DELETE /api/v4/personal_access_tokens/<id>` + `PRIVATE-TOKEN`，204 才算删掉；Web 路由 404 不代表删不掉

**主张**
清理多余 PAT 时，正确入口是 API：`DELETE /api/v4/personal_access_tokens/<id>`，头带 `PRIVATE-TOKEN: <自己的有效 token>`，返回 `204` 即删除成功。走 Web 会话 `DELETE <base>/-/profile/personal_access_tokens/<id>` 会返回 `404` + 一整页 HTML，这是"路由/方法不匹配"，不是"这个 token 删不掉"。

**为什么**
建 PAT 有 Web 表单通道（见 related），容易顺势以为吊销也有对称的 Web 路由；但该页面只提供前端按钮走的别的路径，直接用 `DELETE` 打这个 URL 拿到的是 404 页面。API 端点的鉴权是 token 自己，所以不需要 admin 也能吊销自己名下的令牌——这对"造完临时 token 要收尾"的场景正好够用。

**证据（切片命令 ↔ 结果）**
- Web 通道：`DELETE 10`（`requests` 会话，带 CSRF/cookie）→ `404`，body 是 `<!DOCTYPE html> … <meta content="width=device-width, initial-scale=1" …` 的整页 HTML。
- API 通道：`curl -X DELETE -H "PRIVATE-TOKEN: $T" /api/v4/personal_access_tokens/10` → `http=204`；同一条循环里 `…/11` → `http=204`；紧接着的输出是剩余 token 列表。
- 前提同一会话已验证：该 `PRIVATE-TOKEN` 在 `/api/v4/user` 上是 `{'id': 3, 'username': 'tangfuqiang'}`。

**边界 / 反例**
- `204` 是唯一成功信号；`404` 既可能是 id 不存在也可能是路径写错，先换 API 路径再判。
- 吊销用的是"另一个"有效 token；把正在用于鉴权的那个自己删了，后续请求会立刻 401——收尾顺序是先删多余、最后处理手上这个。
- 本次只验证了"删自己名下"的 id；删别人的 token 需要 admin 权限，没有证据，别外推。
