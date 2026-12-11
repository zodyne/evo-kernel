---
id: gitlab-rails-runner-stdin-on-encoding-error
type: lesson
status: validated
scope: global
domain: gitlab
tags: [gitlab, docker, gitlab-rails, ruby, encoding, heredoc]
triggers:
  - "docker exec <容器> gitlab-rails runner '<内联脚本>' 报 incompatible character encodings: ASCII-8BIT and UTF-8"
  - "要在 GitLab omnibus 容器里跑多行 Ruby（建项目/查用户），单行 -e 写不下或报编码错误（失败信号）"
  - "gitlab-rails runner 报 Please specify a valid ruby command，想放弃 rails runner 改走 API"
  - "脚本里含中文/非 ASCII 文本，经 docker exec 传进容器后 Rails 执行失败"
created: 2026-12-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24f04-dfbb-72e5-a4dc-80e087fb0611
last_verified: 2026-12-08
superseded_by: null
schema_version: 1
related: [docker-gitlab-rails-queries-local-instance-only, gitlab-rails-runner-over-ssh-sudo-needs-tty]
---

# `gitlab-rails runner` 内联脚本报 ASCII-8BIT/UTF-8 编码错误时，改用 stdin heredoc 传入

## 主张

`docker exec gitlab gitlab-rails runner '<内联 Ruby>'` 以
`incompatible character encodings: ASCII-8BIT and UTF-8` 失败时，**不要重写业务代码**；
把同一段脚本从 stdin 喂进去（`docker exec -i gitlab gitlab-rails runner - <<'RUBY' … RUBY`）就能正常执行。
本次这就是从失败到成功的唯一改动。

## 为什么

`runner` 的 `-e` 路径要把脚本文本经 `docker exec` 的 argv 传进容器，再交给 Rails 进程解析；
argv 只有字节、没有编码声明，而脚本里出现非 ASCII 文本（中文注释/字符串）时就会撞上 UTF-8 字符串。
stdin 是流，Ruby 按 `-` 读取整段源码，绕开了 argv 的字节语义。
（这条机制是**候选解释**：本次没有做同一段字节分别走 argv/stdin 的 A/B，见边界。）
本次错误信息本身就把方向指得很清楚（`ASCII-8BIT and UTF-8` 不是权限、不是语法），
但第一版仍按「脚本写错」去改，浪费了一轮。

## 证据（切片命令 ↔ 结果）

- 内联形态：
  `docker exec gitlab gitlab-rails runner ' actor = User.find_by(username: "root") abort "Expected local admin namespace root not found" unles…`
  → `✗ incompatible character encodings: ASCII-8BIT and UTF-8   Command exited with code 1`。
- 改 stdin heredoc：
  `docker exec -i gitlab gitlab-rails runner - <<'RUBY' actor = User.find_by(username: 'root') abort 'Expected local admin namespace root not foun…`
  → `{"id":3,"path":"root/prism","visibility":"private","empty":true,"created":true}`（项目创建成功）。
- 同一会话里另一条纯读取的 `docker exec gitlab awk 'NR<=210 && (…)'` 正常返回源码行号，
  说明容器与 `docker exec` 本身没问题，问题只在 runner 的脚本文本传递方式。

## 边界 / 反例

- 本次没有做「同一段字节分别走 argv / stdin」的 A/B，两次脚本内容也不完全可见；
  因此本条把它写成**操作性判据**（遇此报错先换 stdin），不主张编码异常的唯一根因就是 argv。
- 反过来也成立的部分：`gitlab-rails runner` 对多行/引号很挑（既有条目记过
  `Please specify a valid ruby command`）；heredoc 同时缓解「多行传参」这一类失败。
- `-i` 不能省：不带 `-i` 时 stdin 不会接进容器，`runner -` 会读到空脚本。
- 这条只适用于本机容器（`gitlab-rails` 连的是容器自己的库），不要拿它去改远端实例。
