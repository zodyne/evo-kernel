---
id: glab-subcommand-unrecognized-remote-host-use-api
type: lesson
status: validated
scope: global
domain: gitlab
tags: [glab, gitlab-cli, self-managed, merge-request, api]
triggers:
  - "仓库 remote 指向自建 GitLab（非标准域名/端口），glab mr list 报 none of the git remotes … point to a known GitLab host"
  - "要查某个自建 GitLab 项目有没有 open 的 merge request，但 glab 子命令一个都用不了"
  - "glab api 只回 [] 或一行空输出，分不清是没有数据还是命令没跑通（失败信号）"
  - "同一实例用 curl / glab api 能通，glab mr / glab ci 这类子命令却失败"
created: 2026-12-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a25da1-ade9-7232-9400-839ff24dd34c
last_verified: 2026-12-10
superseded_by: null
schema_version: 1
related: [glab-api-full-endpoint-keeps-port]
---

# 自建 GitLab 仓库里 `glab mr list` 死在「remote host 不认识」：改用 `glab api` 打完整 REST 端点

**主张**：当仓库 remote 指向 glab 不认识的主机（本例自建实例 `MacBook-Air.local:8929`）时，
`glab mr list` 会在**解析 remote 主机**这一步整体失败：
`ERROR none of the git remotes configured for this repository point to a known GitLab host.`
它既不是网络问题也不是 token 问题——子命令根本没走到认证。要查 MR 就直接打 REST：
`glab api "http://<loopback>:8929/api/v4/projects/3/merge_requests?state=opened&per_page=20"`，
返回 `[]` 的含义是「没有 open 的 MR」，不是调用失败。

**为什么**：`glab` 的 `mr` / `ci` 等子命令要先从 `git remote -v` 推断实例，推断不出来就直接终止；
`glab api` 跳过这一步，把 URL 当位置参数用，只要 endpoint 与 token 对就能读。两种失败的报错文本完全不同
（一个是 remote host 无法识别，一个是 connection refused），据此可以判断该换 endpoint 还是该换调用方式。

**证据（切片命令 ↔ 结果）**

- 子命令：`glab mr list 2>&1 | head -20` →
  `ERROR none of the git remotes configured for this repository point to a known GitLab host.`
- 直打 API：`glab api "http://<loopback>:8929/api/v4/projects/3/merge_requests?state=opened&per_page=20" 2>&1 | head -c 1200` → `[]`。
- 对照（同一 URL 的另一种写法）：`glab api "…/merge_requests?state=opened&per_page=20" 2>/dev/null | python3` → 无任何输出。
  这与「没有 open MR」一致：裸 `python3` 无参数时把 stdin 当程序读，`[]` 是合法表达式、执行后不打印任何东西。

**边界 / 反例**

- 本条只主张「子命令失败 + `glab api` 可用」这一组现象；未验证给 glab 补 host 配置（`glab auth status --hostname <host:port>`）
  后 `glab mr list` 能否恢复。
- `[]` 只在 `state=opened` 这一次查询下观测到；分页参数与服务端版本都会改变返回形状。
- 判「有没有数据」不要用管道尾挂裸 `python3`/`jq` 之类的解释器：它们可能把 JSON 当程序或静默吞掉，
  空输出会被误读成「没有」。要判定就先让 JSON 直出（本会话第二次直出即为 `[]`）。
- 端口/endpoint 这一层（`--hostname` 丢端口导致 connection refused）另见 `glab-api-full-endpoint-keeps-port`；
  本条是主机识别阶段的失败，与它症状不同。
