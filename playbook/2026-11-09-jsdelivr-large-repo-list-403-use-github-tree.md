---
id: jsdelivr-large-repo-list-403-use-github-tree
type: playbook
status: validated
scope: global
domain: web-scraping
tags: [jsdelivr, github-api, fluentui-emoji, emoji, http-403, package-size]
triggers:
  - "jsDelivr data API 列大仓库文件返回 403 Package size exceeds"
  - "想批量找 microsoft/fluentui-emoji 某个表情的 PNG 路径，列表接口只给空数组"
  - "GitHub 仓库太大，jsDelivr 的 /v1/packages 接口拿不到文件清单"
  - "要从上千个 emoji/icon 目录里按名称匹配资源"
  - "单文件 CDN 能下，但列目录失败，不知道该换哪个 API"
created: 2026-11-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:38469fcc-de64-4d05-a110-c15fb04ca928
last_verified: 2026-11-07
superseded_by: null
schema_version: 1
related: [raw-github-download-timeout-use-jsdelivr-cdn]
---

# jsDelivr 的包清单 API 对超大仓库返回 403：改用 GitHub API 枚举路径

## 主张

jsDelivr 的 data API 对超大 GitHub 仓库（本会话是 `microsoft/fluentui-emoji`）会返回 `status: 403`、`message: "Package size exceeds…"`，文件列表为空；这时不要继续在 jsDelivr 的清单接口上试，改用 GitHub API 取仓库 SHA 并枚举路径（本会话拿到 1595 个条目），再按目录名匹配需要的资源。

## 证据（命令 ↔ 结果）

- 第一次按关键词解析 jsDelivr 清单：`curl ... https://data.jsdelivr.com/v1/pac…` → `fluent_list.json` 264 B，解析结果 `superhero -> []`、`raising hand -> []`、`health worker -> […`。
- 直接看响应体：`cat fluent_list.json` → `{"type":"gh","name":"microsoft/fluentui-emoji","version":"main","status":403,"message":"Package size exce…`。
- 换 GitHub API：`SHA=$(curl -sS --max-time 60 https://api.github.com/repos/…` → 输出 `1595 superhero -> ['Man superhero', 'Person superhero', 'Woman superhero'] raising hand -> ['Man raising hand', 'Person …`。
- 后续按这些路径下载成功（`dl_emoji.sh` 输出多行 `OK Woman superhero`、`OK Girl` 等）。

## 为什么

响应体自己写了 `status: 403` + `message: "Package size exceeds…"`，说明是包体积上限而不是鉴权失败；同一份清单在 jsDelivr 侧是空的。GitHub API 这次返回了 1595 个路径条目，足够在本地按关键词筛出 `superhero`、`raising hand` 等目录，避免继续在清单接口上试错。

## 边界 / 反例

- 本会话只证明「清单接口 403 → GitHub API 能列出 1595 条路径」；**没有验证**这些资源的单文件 jsDelivr CDN 路径是否仍可用——列目录失败不等于单文件下载失败。
- 要重复跑就先把树结果缓存到本地，别每次重新拉。
- 403 的识别关键是响应体里的 `message: "Package size exceeds…"`；别的 403（鉴权/限流）不要套这条。
