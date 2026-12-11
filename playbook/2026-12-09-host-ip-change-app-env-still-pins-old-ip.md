---
id: host-ip-change-app-env-still-pins-old-ip
type: lesson
status: validated
scope: global
domain: docker-ops
tags: [cvat, docker-compose, env, host-ip, 404, host-header, migration]
triggers:
  - "改完主机 IP，服务端口在监听但用新 IP 访问返回 404"
  - "旧 IP 仍返回 200、新 IP 404（失败信号：应用配置还钉着旧地址）"
  - "迁移 CVAT / docker-compose 应用到一个新内网地址，要清点哪里还写着旧 IP"
  - "curl localhost 通、按 IP 访问不通或被路由到别的站点"
  - "改 IP 收尾要给出『应用层也认新地址』的证据"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23f92-f502-71b6-8c5b-bca3f2bd6d9e
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [ip-change-script-self-rollback-read-own-log, ip-takeover-check-address-free-before-assign]
---

# 主机改了 IP 但应用还钉着旧地址：表现为「新 IP 404 / 旧 IP 200」

**主张**：改完主机 IP、端口也确认在监听之后，若以 IP 访问返回 404，别急着查端口/防火墙——先用 Host 头矩阵（新 IP / 旧 IP / localhost）做对照：**新 IP 404 而旧 IP 200** 就是「应用层仍按旧地址识别自己」的信号，去 `.env` / `docker-compose` 里 grep 旧 IP。本会话在 CVAT 上就是这样：`CVAT_HOST=<old-ip>`（compose 里还有 `${CVAT_HOST:-<old-ip>}` 的默认值），而新地址是 `.201`。

**为什么**：容器化应用常把「自己在什么地址/域名下被访问」做成环境变量（CVAT 的 `CVAT_HOST`、各类 `*_URL`/`*_HOST`），nginx 的 `server_name`、应用生成绝对链接、CSRF/allowed-hosts 都跟着它走。IP 变了但这些变量没变，表现为 404/重定向到旧地址，而不是连接失败——端口探测全绿，于是排查方向被带偏到网络层。

**证据**（session 01a23f92 切片，命令 ↔ 结果）：
- 在新 `<new-ip>` 上按 Host 头逐个 curl：`for h in <new-ip> <old-ip> localhost; do printf "Host: %-16s -> " $h; curl -s …` → `Host: <new-ip> -> 404`、`Host: <old-ip> -> 200`、`Host: localhost -> 404`；同一条输出里另一次探测是 `=== 8081 是谁 === HTTP/1.1 200 O…`。
- 顺着旧 IP 找配置：`awk "/<old-ip>/" /etc/hosts /home/pudgetang/cvat/.env …` → `=== 还有哪里写着 .44 === CVAT_HOST=<old-ip>`，以及 compose 默认值 `CVAT_HOST: ${CVAT_HOST:-<old-ip>}`。

**边界 / 反例**：
- **本会话没有验证「改完 `CVAT_HOST` 后 404 变 200」**；404 的确切机制（nginx `server_name` / 应用 allowlist / 容器内反代）也未定位。本条只主张「404/200 的 Host 对照 → 去查绑旧 IP 的 env」这个诊断动作。
- 「旧 IP 仍返回 200」这一步本会话未查清原因（可能有副地址、或该地址由别的主机应答），不能据此断定「旧 IP 还能用」。
- 反过来，409/403/重定向到旧域名也可能是同一根因；不要把本条窄化成只看 404。
- 改 `.env` 之后要重建/重启容器（env 不会热加载），否则「改了还是 404」会被误判成没改对。

**失败信号（未来命中即该想起本条）**：
- 端口矩阵全绿，但浏览器/curl 用新 IP 打开是 404 或跳到旧地址。
- 只查了 `ss -lnt` / `docker ps` 就宣布迁移完成，没做 Host 头对照。
- `.env`/compose 里 grep 到旧 IP，但收尾报告仍写「IP 已切换完成」。
