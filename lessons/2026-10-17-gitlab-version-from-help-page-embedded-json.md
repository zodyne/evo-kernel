---
id: gitlab-version-from-help-page-embedded-json
type: lesson
status: candidate
scope: global
domain: git
tags: [gitlab, self-hosted, version-probe, help-page, html-entities, anonymous]
triggers:
  - "只知道内网 GitLab 地址，要确认实例版本以判断某功能（Package Registry / Deploy Token / 可见性控制）是否支持"
  - "匿名 curl /api/v4/version 返回 401 Unauthorized，拿不到版本号（失败信号）"
  - "curl GitLab 根路径 302 到登录页，但 /help 返回 200，想换一个口径拿实例指纹"
  - "grep GitLab /help 页里的 gitlab_version 只看到 &quot; 实体，正则取不到数字（失败信号）"
created: 2026-10-17
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:bd8304d6-dda7-43de-bc82-fec3ae5e765e
last_verified: 2026-10-17
superseded_by: null
schema_version: 1
related: [gitlab-anonymous-private-visibility-check]
---

# 匿名取自建 GitLab 版本：/api/v4/version 401 时，读 /help 页内嵌 JSON 的 gitlab_version（先 html.unescape）

## 主张

自建 GitLab 在匿名态下 `/api/v4/version` 返回 `401`，但 `/help` 页仍返回 `200`，版本号就在该页内嵌的 `gitlab_version` JSON 里；解析前必须先把 HTML 实体反转义，否则 `&quot;` 会让正则拿不到结构。

## 为什么

判断「这个版本支不支持某能力」必须先拿到精确版本，而匿名 API 被拒时网页端往往仍开放。GitLab 的 `/help`（帮助页）会在页面脚本里内嵌 `gitlab_version` 对象，包含 major/minor/patch，足以定位版本；直接对原始 HTML 跑正则只能看到 `gitlab_version&quot;:{&quot;major&quot;:16` 这类被转义的片段，`html.unescape` 之后才能按正常 JSON 结构提取。

## 证据（会话切片命令 ↔ 结果）

- `curl -sS -o /dev/null -w 'root:%{http_code}\n' http://<内网 GitLab>/` + `curl -sS http://<内网 GitLab>/api/v4/version` + `/help` 状态 → `root:302`、`{"message":"401 Unauthorized"}`、`help:200`。
- `curl -sS http://<内网 GitLab>/help | grep -oiE '<title>[^<]*</title>|gitlab_version[^,<]*|GitLab [A-Za-z]+ Edition[^<]*'` → `<title>帮助 · GitLab</title> gitlab_version&quot;:{&quot;major&quot;:16 ... GitLab Enterprise`（可见实体转义）。
- `curl -sS http://<内网 GitLab>/help | python3 -I -c 'import sys,html,re; t=html.unescape(sys.stdin.read()); print(re.findall(r"gitlab_versio...'` → `['gitlab_version":{"major":16,"minor":6,"patch":0,"suffix_s":""},...]`，据此确认实例为 16.6.0。

## 边界 / 反例

- 只适用于未禁用 `/help`、且页面模板仍内嵌 `gitlab_version` 的版本；若帮助页被关闭或改为外链，需要换指纹口径。
- 版本号只说明「代码版本」，不代表 License/edition 能力全开；本会话输出里同时出现 `GitLab Enterprise`，但 edition 与具体功能开关不能仅凭该字段断定。
- 结论有时效：实例升级后需重新探测；不要把该版本号写进长期文档而不标探测日期。
