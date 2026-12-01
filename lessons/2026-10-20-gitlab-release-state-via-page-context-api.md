---
id: gitlab-release-state-via-page-context-api
type: lesson
status: candidate
scope: global
domain: ci-cd
tags: [gitlab, api, playwright, release, tag, package-registry, verification]
triggers:
  - "要核对内网 GitLab 某版本的 Release / tag / 包是否还在，手上只有网页登录会话、没有 PRIVATE-TOKEN"
  - "用 Playwright 点 GitLab 页面元素，locator.fill 等 data-testid 超时或报 strict mode violation（失败信号）"
  - "准备在 GitLab 网页上逐个点删除 Release / tag / 包，想改成可复核的脚本"
  - "私有项目和公开镜像项目各有一份 Release，要一次查完两边的发布态"
created: 2026-10-20
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:170882de-b80f-4812-9e61-ad720e998ac7
last_verified: 2026-10-20
superseded_by: null
schema_version: 1
related: [gitlab-variant-pipeline-package-prune, node-playwright-global-node-path, gitlab-release-asset-login-html-not-binary, gitlab-release-version-empty-pipeline-green-no-release]
---

# 用已登录页面的 fetch 打 `/api/v4` 核对/删除 GitLab 发布态，别跟 UI 选择器缠斗

**主张**
在 Playwright 里登录一次 GitLab 后，用 `page.evaluate` 在页面上下文 `fetch('/api/v4/projects/<id>/releases|repository/tags|packages')`，能一次拿到私有项目与公开镜像项目两边的发布态（HTTP 200 + JSON），并用同源 `DELETE .../releases/<tag>` 删掉该版本；这条通道不依赖页面 DOM，而 UI 侧按 `data-testid` / 下拉按钮定位会超时或撞 strict mode violation。

**为什么**
发布态核对要的是「对象在不在」，API 直接回 JSON 与状态码，可逐条复核；UI 上对应的表单/列表是动态渲染的，选择器随页面结构变化。本会话先试 UI（按 `[data-testid="ci-variables..."]` 填变量、点 `[data-target="trk"] button` 选跟踪库），两次都报错；改走页面内 fetch 后，release / tag / packages 六个端点全部 200，DELETE 也直接回显被删对象 JSON。

**证据（切片命令 ↔ 结果）**
- `gl_fill_test.js` 在流水线表单里 fill → `rows 3 relRow 0 ERR locator.fill: Timeout 30000ms exceeded ... waiting for locator('[data-testid="ci-vari`（UI 选择器等不到元素）。
- `gl_fill_test2.js` 点跟踪库下拉 → `marked { rel: true, trk: true } ERR locator.click: Error: strict mode violation: locator('[data-target="trk"] button.gl-`（同一选择器命中多个元素）。
- `gl_api_discover.js`（登录后页面上下文 fetch）→ `API status ok #89 ref=v1.1.0-beta status=success source=push sha=16ac3d6 created=2026-10-19T02:02:04.070Z #88 ref=main s...`。
- `gl_beta_archive.js` 一次查两边 → `private release status 200 public release status 200 private tag 200 public tag 200 private pkgs [{"id":46,"name":"libsu`。
- `gl_beta_delete.js` / `gl_v110_delete.js` → `200 /api/v4/projects/167/releases/v1.1.0-beta {"name":"v1.1.0-beta（预发布）",...,"tag_name":"v1.1.0-beta",...`；`200 /api/v4/projects/167/releases/v1.1.0 {"name":"v1.1.0",...`（DELETE 回显被删对象）。

**边界 / 反例**
- 本条只覆盖「读 / 删发布态」。触发流水线本次仍走网页表单并成功（`03:19:28 form filled 03:19:29 pipeline 90`、`03:31:50 form filled; tracker text v1.0.12-beta 03:31:51 pipeline 92`），不能据此认为 API 触发同样可行。
- 只对 release 端点发过 DELETE；tag 与 packages 是分开查询的独立端点，删 release 是否连带删 tag/包，本切片未验证。
- `projects/167` 只是其中一个项目；私有项目与公开镜像项目各有一套对象，要分别打。
- 页面内 fetch 靠登录 cookie，换无头/无会话环境需另配 token；接口路径里的项目 id 要从实际页面确认，不能猜。

**失败信号（未来命中即该想起本条）**
- `locator.fill ... Timeout 30000ms exceeded` 或 `strict mode violation` 出现在 GitLab 页面。
- 想确认「vX.Y.Z 的 Release/tag/包删干净没有」，却只有网页截图可看。
- 私有项目查完就准备收工，忘了公开镜像项目还有一份。
