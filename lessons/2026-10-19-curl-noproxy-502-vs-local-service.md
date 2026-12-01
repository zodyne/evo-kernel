---
id: curl-noproxy-502-vs-local-service
type: lesson
status: candidate
scope: global
domain: networking
tags: [curl, proxy, 502, 本地服务, 排障]
triggers:
  - "访问本机/局域网服务（http://<host>.local:<port>）返回 502 Bad Gateway 且 Content-Length: 0"
  - "服务端口确实在监听、nginx error log 是 0 字节，外部 curl 还是 502（失败信号）"
  - "怀疑代理吞掉了到本地端口的请求，准备去改 nginx / GitLab / 应用配置"
  - "curl 加 --noproxy '*' 后同一 URL 立刻 200"
created: 2026-10-19
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:37b4c28f-2d95-46aa-8d78-bc71e9244275
last_verified: 2026-10-19
superseded_by: null
schema_version: 1
related: [proxy-no-proxy-gap-enumerate-all-consumers]
---

本机服务返回 `502 Bad Gateway` + `Content-Length: 0` 时，先做一次 `curl --noproxy '*'` 的 A/B；若立刻 200，则 502 是中间代理合成的，服务本身没病——不要再去改 nginx / 应用配置。

## 证据（GitLab 容器，宿主 8929）

1. 裸 curl 反复 502：`curl -sS -o /dev/null -w 'sign_in=%{http_code}' http://MacBook-Air.local:8929/users/sign_in` → `sign_in=502`（多次，含 `help=502`），响应头 `HTTP/1.1 502 Bad Gateway` + `Content-Length: 0`。
2. 服务侧看着是好的：容器内 `grep -nE "listen|server_name|proxy_pass" /var/opt/gitlab/nginx/conf/gitlab-http.conf` 无输出、nginx `error.log` 0 字节；容器内 `/proc/net/tcp` 有 `00000000:22E1 ... 0A`（8929 在 LISTEN）。
3. 同 URL 加 bypass：`curl --noproxy '*' ... http://MacBook-Air.local:8929/...` → `code=200 time=0.069767s`。

`Content-Length: 0` 且没有服务端日志，是代理合成错误页的典型指纹；有 nginx 在背后时 502 通常会带 body 并写 error.log。

## 边界

bypass 后仍然失败时，先核对目标 IP 是不是本机，再判"服务没起"：本会话 `--noproxy '*'` 打 `<lan-ip>` 得到 `curl: (28) Connection timed out`，而 `ipconfig getifaddr en0` 实际是 `<lan-ip>`，换成它之后 `code=200`。把"IP 写错"当成"服务挂了"是这类排障的第二个坑。
