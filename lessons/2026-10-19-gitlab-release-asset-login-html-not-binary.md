---
id: gitlab-release-asset-login-html-not-binary
type: lesson
status: candidate
scope: global
domain: gitlab
tags: [gitlab, release-asset, download, authentication, file-type, silent-failure]
triggers:
  - "curl 下载 GitLab Release 附件得到 302 / 106 字节 HTML，文件名却是 .a 或 .so"
  - "脚本把登录页 HTML 当成二进制库去 ar/nm，报 file format not recognized"
  - "私有项目附件下载没有报错，但文件大小只有几百字节"
  - "要拉 tracker 的 libgtrack-linux-arm.a、headers.tar.gz 或 Release 附件"
  - "下载后准备直接解包/链接，还没验证内容类型"
created: 2026-10-19
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:3354e129-397a-4ebc-a9fb-2fcb6f477090
last_verified: 2026-10-19
superseded_by: null
schema_version: 1
related: [gitlab-anonymous-private-visibility-check, gitlab-private-project-api-404-not-missing]
---

# 无认证下载 GitLab Release 附件会把 106 字节登录页 HTML 存成 .a：先验 file/大小，再用已认证会话重取

## 主张

下载私有 GitLab 项目的 Release 附件时，没有有效凭据的请求不会报“未授权”，而是返回 `302`，响应体是登录页形态的 `text/html`；`curl` 保存下来的内容约 106 字节，但文件名仍是 `libgtrack-linux-arm.a`。因此下载后必须用 `file`/大小/`ar t` 验证类型，发现是 HTML 就改用已认证会话重取，不能直接把它当静态库。

## 为什么

HTTP 客户端只按 URL 文件名落盘，不会因为响应是登录页就改扩展名；`curl` 不加 `-f` 时 302 的响应体也会被当成正常内容。错误在后续 `ar`/链接阶段才暴露，看起来像“库损坏”，实际是认证问题。本会话里同一附件后来用已认证的导入脚本下载成功，大小 54448 字节、8 个目标文件。

## 证据（会话切片命令 ↔ 结果）

- 无认证下载 Release 附件：
  `download: 302 size=106 type=text/html; charset=utf-8`；
  `libgtrack-linux-arm.a: HTML document text, ASCII text, with no line ...`。
- 猜测的 API 下载路径同样失败：
  `api download: 404 size=25`，内容 `{"error":"404 Not Found"}`。
- 已认证重取后成功：
  `下载 libgtrack-linux-arm.a：54448 字节，8 个目标文件，版本标记 UCM221_TRACK_VERSION=0x100C`。
- 同会话里对公开项目附件的匿名下载则返回 200（`include.tar.gz HTTP 200 14390`、`libSPX_ALG.so HTTP 200 158768`），说明 302/HTML 是私有项目缺凭据的信号，不是文件本身坏了。

## 边界 / 反例

- 公开项目的 Release 附件可能对匿名用户就是 200；不要把所有 302 都当成附件损坏。
- `curl -L` 只会把完整登录页存下来，仍然不是二进制；用 `-f`/`--fail`、检查 `Content-Type`，或先 `file` 再解包。
- 不能用“文件大小看起来差不多”判断成功；本会话的错误文件只有 106 字节，正确文件是 54448 字节。
- API 路径不要靠猜：本会话猜的 `/downloads/` API 返回 404 JSON，正确做法是从 Release 的 assets 列表取链接或走已认证的下载脚本。
