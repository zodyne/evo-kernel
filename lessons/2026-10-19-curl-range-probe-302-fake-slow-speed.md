---
id: curl-range-probe-302-fake-slow-speed
type: lesson
status: candidate
scope: global
domain: networking
tags: [curl, 测速, range, 302, 代理, 下载]
triggers:
  - "用 curl -r 0-N 测下载带宽，speed_download 只报几 B/s 到几十 B/s"
  - "测速样本的 http_code 是 3xx 而不是 200/206，却据此判『链路或代理不可用』（失败信号）"
  - "怀疑 packages/镜像源限速，想先抓一小段样本估真实速率"
  - "并发分段下载前想先探单连接速度作基线"
created: 2026-10-19
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:37b4c28f-2d95-46aa-8d78-bc71e9244275
last_verified: 2026-10-19
superseded_by: null
schema_version: 1
related: [proxy-slowness-check-direct-baseline]
---

`curl -r 0-N` 测速必须先看 `http_code`：若返回 302 且 `size_download` 只有十几字节，`speed_download` 测的是**重定向响应体**，不是带宽；这时"11B/s"是测量伪影，不能据此判死链路。

## 证据

1. 探针：`curl -sS -r 0-10485759 -o /tmp/gl-speed-test.bin -w 'http=%{http_code} speed=%{speed_download} size=%{size_download}' https://packages.gitlab.com/gitlab/gitlab-ce/ubuntu/pool/main/g/gitlab-ce/gitlab-ce_18.11.12-ce.0_amd64.deb` → `http=302 speed=11B/s size=10 time=0.897s`，落盘文件 10 字节。
2. 同一 URL 真下起来是另一个量级：宿主分段下载 `rate=493KB/s`（`total_bytes=465084416 percent=32.2% elapsed=920s`）。

11B/s vs 493KB/s 差四个数量级，说明第 1 步测的根本不是传输。判据很简单：`size_download` 远小于请求的 range 长度 + `http_code` 是 3xx ⇒ 跟随 `Location`（`-L`，并按需保留 `-r`）重量。

## 边界

302 本身不是故障：源站把 range 请求重定向到 CDN 是常态，此时应该带上 range 跟着跳转，而不是换镜像。真正该怀疑链路的是 `http_code` 200/206 但 `speed_download` 仍然极低——那是另一个结论（见 `proxy-slowness-check-direct-baseline`）。
