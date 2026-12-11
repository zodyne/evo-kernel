---
id: download-http-200-incomplete-verify-sha256
type: lesson
status: validated
scope: global
domain: networking
tags: [curl, download, sha256, dmg, mirror, libreoffice]
triggers:
  - "下载大体积 DMG/安装包后准备直接安装，手上只有 HTTP 200 和『下载完成』"
  - "curl 报 HTTP=200、速度也正常，但落盘字节数或 sha256 与厂商清单对不上（失败信号）"
  - "官方下载站 302 到多个地理镜像，不知道该选哪个、怎么确认下全了"
  - "brew cask 安装反复失败或提示文件损坏，想手动下载再校验"
  - "要证明手里的安装包与厂商发布的是同一份字节"
created: 2026-12-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24f04-dfbb-72e5-a4dc-80e087fb0611
last_verified: 2026-12-08
superseded_by: null
schema_version: 1
related: [curl-range-probe-302-fake-slow-speed, arxiv-download-proxy-truncation]
---

# HTTP 200 + 3.4 MB/s 仍可能是截断下载：用厂商 `.sha256` 定成败，别用状态码/速度

## 主张

大文件（本次是 LibreOffice 26.8.3 的 macOS aarch64 DMG）下载，**HTTP 200 和可观的 speed 都不能证明文件完整**。
本次一次下载返回 `HTTP=200 received=300731117 speed=3437743 B/s`，仍被判失败（未下全）；
只有把本地 `shasum -a 256` 与厂商发布的 `.sha256` 逐字对上（`66524a23…5454`），才能认定这份 DMG 可用。
镜像初筛可以用 `curl --range 0-2097151` 测吞吐，但**最终判据必须是全量文件的哈希**。

## 为什么

CDN/镜像在连接中断时可能已经回了 200 并把响应体写到一半，`curl` 的退出码与 `-w '%{http_code}'`
都只反映「请求成功」；`speed_download` 是按已收字节算的，截断后依然好看。
把 200 当完成，后面安装/挂载才报损坏，或者更糟：装上一个不完整的包还以为是版本问题。

## 证据（切片命令 ↔ 结果）

- 期望值来源：`brew info --cask --json=v2 libreoffice | jq -er '.casks[0] | …'` →
  `Cask URL and checksum: 26.8.3	https://download.documentfoundation.org/libreoffice/stable/26.8.3/mac/aarch64/LibreOffice_…`
  （cask 元数据同时给出官方 URL 与 sha256，可当作独立于下载站的期望值）。
- 镜像初筛（2 MiB range，16s 上限）：
  `NJU status=206 bytes=2097152 speed=748296 B/s`；
  `Yamagata` → `curl: (28) Operation timed out … with 1523226 out of 2097152 bytes received`；
  `NCHC status=206 bytes=2097152 speed=138162 B/s`；
  `BFSU status=206 bytes=2097152 speed=1795509 B/s`。
- 一次全量下载失败：`✗ HTTP=200 received=300731117 speed=3437743 B/s`（步骤以 ✗ 结束）。
- 哈希对账：`shasum -a 256 <dmg>` →
  `66524a2350123ab7dfd48c76be86f3e8e371fb2e2acb606cd0e734e9aa455454`；
  厂商 sidecar：` .sha256: 66524a2350123ab7dfd48c76be86f3e8e371fb2e2acb606cd0e734e9aa455454  LibreOffice_26.8.3_MacOS_aarch64.dmg`
  （完全一致，随后才安装）。

## 边界 / 反例

- 本条不主张「官方镜像不可用」：同一次探测里官方 URL 只是 302 到地理镜像，镜像本身可下；
  失败的是「只看 200/速度就收货」这个判据。
- range 探测只能估吞吐，**不能**证明整文件可下完（Yamagata 的 range 就中途超时）；
  探针选出来的最快镜像仍需全量 + 哈希复核。
- 没有记录期望总字节数，所以「300,731,117 字节」只能说明该次步骤失败，不能反推文件应有多大；
  有 `.sha256`/`.meta4` 时优先用哈希与 Content-Length 双重校验。
- 若厂商不提供哈希，退化为：比对 `curl -w '%{size_download}'` 与 `Content-Length`，并对归档做可读性/解包验证。
