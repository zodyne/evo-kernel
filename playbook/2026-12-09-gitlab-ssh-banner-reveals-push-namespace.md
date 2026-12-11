---
id: gitlab-ssh-banner-reveals-push-namespace
type: lesson
status: validated
scope: global
domain: gitlab
tags: [gitlab, ssh, username, namespace, push-to-create, 探测]
triggers:
  - "不知道自己在内网 GitLab 上对应哪个用户名/namespace，但要用 push-to-create 建库"
  - "手上有能登录的 SSH key，但没有 token、也不想开网页确认账号名"
  - "ssh -T git@<gitlab-host> 返回 Welcome to GitLab, @<user>!，不确定这行算不算账号证据"
  - "git push 到 <namespace>/<repo>.git 报权限错，怀疑 namespace 写的是别人/自己猜的"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a254e9-9e1b-777a-ae7d-87302ec63891
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [gitlab-push-to-create-private-project]
---

# GitLab 的 SSH 欢迎语（`Welcome to GitLab, @<user>!`）就是你 push-to-create 该用的 namespace

## 主张

要在内网 GitLab 上按 push-to-create 建库、但不确定用哪个 namespace 时，直接
`ssh -o BatchMode=yes git@<gitlab-host>`（`-T` 亦可）：GitLab Shell 的欢迎语会打印
`Welcome to GitLab, @<user>!`，这个 `<user>` 就是当前这把 SSH key 在实例上的账号，
也就是你个人 namespace 的名字。用它拼 `git@<gitlab-host>:<user>/<repo>.git` 推送，一次即建库——
不需要 token、不需要开网页、不需要 `glab auth status`（后者只反映 CLI 自己的登录状态，跟 SSH 身份是两条线）。

## 为什么

push-to-create 用到的权限来自 SSH key 所属用户，而欢迎语属于 SSH 认证握手本身：能打印出
`@<user>` 说明「这把 key 已被实例认可」且「服务端认这个账号」，正好覆盖建库所需的两个前提。
它比猜用户名可靠（本地用户名、git `user.name`、repo 目录名都可能与 GitLab 账号无关），
也比走 API 便宜（不需要 PAT，不会踩到「token 只对其它实例有效」那类 401）。

## 证据（切片命令 ↔ 结果；主机地址略，切片对长命令有截断）

一次探测里同时拿到 HTTP 状态与 SSH 身份：

```
$ cd /Users/zodyne/Dev/afm761-dev && curl -s -o /dev/null -w "gitlab http: %{http_code}\n" --max-time 6 http://<gitlab-host>/ ; ssh -o BatchMode=yes -o …
  ↳ gitlab http: 200 Welcome to GitLab, @<user>!
```

随后用这个用户名拼远端并推送，远端回显项目被创建（私有），证明该 namespace 确实可写：

```
$ cd /Users/zodyne/Dev/afm761-dev && GIT_SSH_COMMAND='ssh -o BatchMode=yes -o ConnectTimeout=8' git push git@<gitlab-host>:<user>/viewer.git viewer
  ↳ check: PASS remote:  remote:  remote: The private project <user>/viewer was successfully created.         remote:
```

## 边界 / 反例

- 欢迎语里的账号 = 这把 key 的主人，不是「你有权往任何 namespace 推」的证明：建到别人/群组
  namespace 仍需该处的创建权限。
- 欢迎语依赖 GitLab Shell 的 greeting 没被定制/静音；若只拿到 `PTY allocation request failed` 或空输出，
  这条路要换（例如查 `git remote -v` 里既有仓库的 URL、或走网页）。
- 这条只回答「我是谁」；「实例默认可见性是不是 private」「这个实例有没有开 push-to-create」仍需推一次才知道
  （见 `gitlab-push-to-create-private-project` 的边界）。
- 若 key 有多把/多实例，先确认 `ssh -v` 实际用的是哪把 key，避免欢迎语反映的是另一台/另一个账号。

## 失败信号（未来命中即该想起本条）

- 手里只有一个 ssh key、没有 PAT，却先去翻 keychain / glab 配置找用户名或 token。
- `git push` 报项目/namespace 权限错，而 namespace 是从本地目录名或 git `user.name` 猜来的。
- 有 `Welcome to GitLab, @xxx!` 这样的输出被当成无用欢迎语忽略掉。
