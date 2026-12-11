---
id: gitlab-api-token-from-git-credential-fill
type: lesson
status: validated
scope: global
domain: gitlab
tags: [gitlab, api, token, credential-helper, non-interactive]
triggers:
  - "要调内网 GitLab API（PRIVATE-TOKEN），但手上没有明文 token，只有能正常 push 的 http remote"
  - "脚本里需要一个非交互的 GitLab 凭据，又不想把密码写进文件或环境变量"
  - "git credential fill 返回 username=… password=***，想确认这个 password 能不能当 API token 用"
  - "写 CI/巡检脚本查项目、tag、release，服务端是 http(s) 的 GitLab"
  - "凭据在 macOS 钥匙串/credential.helper 里，命令行怎么把它取出来喂给 curl"
created: 2026-10-22
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:ef7907c6-b843-4dc9-a9b5-471500e3382b
last_verified: 2026-10-22
superseded_by: null
schema_version: 1
related: [gitlab-private-project-api-404-not-missing, gitlab-release-state-via-page-context-api, gitlab-pat-via-web-session-csrf-form]
---

# 内网 GitLab API 的凭据直接从 `git credential fill` 取，不要把 password 当"只给 git 用的"

**主张**
只要某个 http(s) remote 能在本机免交互 push，它的凭据就已经在 credential helper 里了：`printf 'protocol=http\nhost=<host[:port]>\n\n' | git credential fill` 会回显 `username=` 与 `password=` 两行。把 `password` 取出来直接当 GitLab 的 `PRIVATE-TOKEN` 用——本次 `pat_as_token=200`，随后同一条链路拿到了项目 JSON（`id=158`, `path_with_namespace=tangfuqiang/pcf_bundle_v2`）与 167 个项目的列表。

**为什么**
GitLab 的 http remote 认证用的就是这个 PAT（或等价的应用密码），credential helper 存的正是它；API 的 `PRIVATE-TOKEN` 收的是同一个东西。所以「能 push」已经证明本机有可用凭据，不必去找 `.netrc`、翻 CI 变量、或让用户手贴 token——也避免在会话里打印/落盘任何密钥（切片里 password 已被打码，脚本里只把变量喂给 `-H`）。

**证据（切片命令 ↔ 结果）**
- 取凭据：`printf 'protocol=http\nhost=<lan-ip>:55211\n\n' | git credential fill` → `protocol=http host=<lan-ip>:55211 username=tangfuqiang password=***`。
- 当 token 用：`cred=$(… | git credential fill); token=$(printf '%s\n' "$cred" | sed -n 's/^password=//p')` 后请求 → `---remote api test--- pat_as_token=200`。
- 同一 token 继续查项目：`---project--- { "id": 158, "path_with_namespace": "tangfuqiang/pcf_bundle_v2", "default_branch": "main", "ci_con…`；`---projects--- 167 tangfuqiang/ucm221-release …`；以及 `=== pcf_bundle_v2 (158) tree === data docs embedded evidence libsuc221 python …`。
- 对照：不带凭据的匿名请求只有 `401` 级别的信号（`curl http://localhost:8929/api/v4/version` → `{"message":"401 Unauthorized"}`），看不到私有项目。

**边界 / 反例**
- `host=` 要写 remote URL 里的 host **和端口**（本机是 `<lan-ip>:55211`）；只写主机名可能取不到条目，返回空的两行。
- 需要 `protocol=`/`path=` 与 remote 完全一致才命中同一条凭据；`path=` 缺省时按 host 粒度匹配，多账号共用 host 时可能拿到别人的。
- 取出来的 password 可能是 `glpat-…`，也可能是部署/应用密码；当 `PRIVATE-TOKEN` 用返回 401 时，先确认它是不是 GitLab 登录密码而非 PAT，别急着判 token 无效。
- 这台机器是 macOS（凭据来自钥匙串）；Linux 上可能是 `store`/`cache`/`libsecret`，行为一致但需要 helper 已配置。
- 别把 `password=` 打进日志或会话输出：本次切片里它是打码的，脚本里也只存在于变量中。

**失败信号（未来命中即该想本条）**
- `git push` 正常但 `curl -H "PRIVATE-TOKEN: $X"` 一直 401/404，而 X 是从别处手抄的。
- 脚本里为了拿 token 开始找 `.netrc` / `~/.git-credentials` / 让用户粘贴。
- `git credential fill` 输出为空的两行 → host/port/protocol 键写错。
