---
id: hermes-installer-git-https-hang-use-ssh-repo-url
type: lesson
status: candidate
scope: global
domain: llm-tooling
tags: [hermes, installer, git, ssh, proxy, clone]
triggers:
  - "跑 hermes 的 install.sh 后长时间没有新输出，~/.hermes 下只有一个空目录（失败信号）"
  - "git ls-remote / git clone 走 https://github.com 卡满 60-120s 超时，但 curl 同域名返回 200（失败信号）"
  - "想用 git -c http.proxy=... 指到 localhost:1080 让 git 出网"
  - "要给 hermes 安装器换仓库地址（HERMES_REPO_URL）"
  - "ssh -T git@github.com 能认证，但拉代码仍在用 HTTPS remote"
created: 2026-10-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:32ee45cd-5448-45de-bba1-08a8290736fe
last_verified: 2026-10-28
superseded_by: null
schema_version: 1
related: [2026-09-13-git-clone-http2-framing-fallback-tarball, proxy-no-proxy-gap-enumerate-all-consumers]
---

# hermes 安装器卡在 clone 时，把仓库地址换成 SSH（`HERMES_REPO_URL=git@github.com:...`）

**主张**：本机上 `git` 走 HTTPS 访问 GitHub 会挂死（`git ls-remote https://github.com/NousResearch/hermes-agent.git` 120 s 超时被转后台；显式 `-c http.proxy=socks5h://localhost:1080` 与 `-c http.proxy=http://localhost:1080` 各自 60 s 超时），而同机 `ssh -T git@github.com` 立即认证成功。因此 hermes 安装器不要用默认 HTTPS 仓库地址，改用 `HERMES_REPO_URL=git@github.com:NousResearch/hermes-agent.git`——改这一处之后安装器才真正把仓库 clone 下来（253 M）继续进入后续 stage。

**为什么**：安装器第一步就是 clone 仓库；git 卡住时它的 TUI 只是停在横幅/无新输出，看起来像“安装器卡死”，实际是 git 在网络层无限等待。已经验证 SSH 通道可用，把传输层换掉比反复调代理参数、改 `git config` 更快。用 `curl -I https://github.com` 秒回 `HTTP/2 200` 只能证明“有出网”，不能证明 git 这条路径可用——两者必须分开测。

**证据（本会话切片，命令 ↔ 结果）**：

- `$ git ls-remote https://github.com/NousResearch/hermes-agent.git HEAD` → `Command did not complete within its 120s timeout and was moved to the background`。
- `$ git -c http.proxy=socks5h://localhost:1080 ls-remote https://github.com/NousResearch/hermes-agent.git HEAD` → 60 s 超时转后台；`-c http.proxy=http://localhost:1080` 同样 60 s 超时。
- 对照：`$ curl -sS -I --max-time 15 https://github.com` → `HTTP/1.1 200 Connection established` + `HTTP/2 200`；`$ ssh -o BatchMode=yes -o ConnectTimeout=10 -T git@github.com` → `Hi zodyne! You've successfully authenticated...`。
- `$ HERMES_REPO_URL=git@github.com:NousResearch/hermes-agent.git bash /tmp/hermes-install.sh --non-interactive` → `du -sh ~/.hermes/.hermes-clone-*` 得到 `253M`，安装器继续往下走。

**边界 / 反例**：

- 没有定位 HTTPS 挂死的根因（本地 socks/http 代理对 git 的行为、HTTP2、还是 MITM 都不确定）；本条只主张“这台机器上改走 SSH 可解”，不外推成“git 代理参数没用”。
- `HERMES_REPO_URL` 是从安装脚本里读到的变量名，并且只验证了它对 `NousResearch/hermes-agent.git` 这一个仓库生效；别的安装器/脚本不一定认这个名字。
- 换 SSH 前需要 `ssh -T git@github.com` 返回成功，否则只是把“挂死”换成“Permission denied”，见 `ssh-publickey-denied-try-existing-key-before-generating`。
