---
id: nohup-script-without-exec-bit-silent-launch-failure
type: lesson
status: candidate
scope: global
domain: process-management
tags: [nohup, permission-denied, background-process, launch-verification, local-server]
triggers:
  - "nohup <脚本> 起本地服务，日志里只有 Permission denied、端口无人监听（失败信号）"
  - "后台启动脚本后前台已打印『已启动』/退出码为 0，但服务其实没起来"
  - "要后台跑一个没加执行位的 serve.sh / dev server，又不想先 chmod +x"
  - "向别人报『服务已启动 / 页面可访问』之前，想确认真有进程在监听"
  - "nohup 的错误被重定向进日志，调用方只看见了启动回显"
created: 2026-09-29
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0ebe6-88b8-74db-8897-c0680950f977
last_verified: 2026-09-29
superseded_by: null
schema_version: 1
related: [brew-services-start-not-equal-port-listening, macos-no-setsid-background-launch-silently-fails]
---

# nohup 直接跑无执行位的脚本 = 静默启动失败：换 `nohup bash <script>` 并以探活验收

## 主张

`nohup <script>` 直接执行一个**没有执行位**的脚本不会成功，但 `nohup: ...: Permission denied` 只写进重定向日志，前台的启动逻辑仍继续打印「已启动」；显式改用 `nohup bash <script>` 指定解释器即可绕过执行位，且必须以端口/HTTP 探活（`lsof`/`curl`）确认「真的起来了」，不能拿启动回显当证据。

## 为什么

`nohup` 只是忽略 SIGHUP、重定向 stdio，最终仍要 `execve` 目标文件；没有 +x 位就 `Permission denied` 并立即退出。这条错误进的是被重定向的日志，调用方若只看「命令已发出、打印了启动语」就误判成功——本会话启动逻辑在服务没起时仍回显 `已启动: 000`，直到读日志 + `lsof` 才暴露；换 `bash` 显式解释器后同一探活得 `HTTP 200`。

## 证据（切片命令 ↔ 结果，逐字）

- 失败启动：`curl ... || { nohup /Users/zodyne/Dev/skills-learning/scripts/serve.sh >/tmp/skills-learning-serve.log 2>&1 & ... }` ↳ `已启动: 000 课程可达性: 000`（回显与可达性自相矛盾）。
- 看日志与端口：`cat /tmp/skills-learning-serve.log; lsof -nP -iTCP:8890 -sTCP:LISTEN || echo "端口无人监听"` ↳ `nohup: /Users/zodyne/Dev/skills-learning/scripts/serve.sh: Permission denied --- 端口无人监听`。
- 修复后：`nohup bash /Users/zodyne/Dev/skills-learning/scripts/serve.sh >/tmp/skills-learning-serve.log 2>&1 & sleep 1.5; curl ...` ↳ `课程页 HTTP: 200 已在浏览器打开`。

## 边界 / 反例

- 仅当脚本没有执行位时命中；脚本已 `+x` 时 `nohup <script>` 正常，不必套 `bash`。
- `Permission denied` 也可能来自父目录权限/ACL，不全是执行位；两种成因都同样只落在 nohup 日志里，先读日志再定性。
- 探活要打真实服务入口（端口/HTTP）；`sleep 1.5` 后探一次是本次做法，慢启动服务应轮询重试。
- 与 `macos-no-setsid-...`（setsid 不存在）、`brew-services-...`（start 回显 ≠ 监听）相邻但根因不同：这条的根因是目标文件不可执行。

## 失败信号（未来命中即该想起本条）

- nohup 日志首行是 `Permission denied`，而调用方只看启动回显就报成功。
- 报「服务已启动」时 `lsof` 无监听、`curl` 返回 000。
- 修 `chmod +x` 之前就可以先用 `nohup bash <script>` 验证解释器路径是否可行。
