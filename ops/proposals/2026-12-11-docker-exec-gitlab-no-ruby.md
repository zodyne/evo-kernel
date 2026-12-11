---
id: docker-exec-gitlab-no-ruby
type: lesson
status: candidate
scope: global
domain: gitlab
tags: [gitlab, docker, omnibus, ruby, gitlab-rails-runner, docker-cp]
triggers:
  - "用 docker exec <gitlab 容器> ruby -e '...' 读取或执行 GitLab 的 Ruby 源码 / 服务逻辑"
  - "docker exec 报 exec: \"ruby\": executable file not found in $PATH（失败信号）"
  - "想确认 CreateService / MergeService 这类 GitLab 内部实现，手上只有 omnibus 容器"
  - "要在容器里跑一段 Ruby 改数据，分不清该用 ruby 还是 gitlab-rails runner"
  - "在宿主机上读不到容器内 /opt/gitlab/embedded/service 下的源码，准备放弃源码核实"
created: 2026-12-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24f04-dfbb-72e5-a4dc-80e087fb0611
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [gitlab-rails-runner-stdin-on-encoding-error, docker-gitlab-rails-queries-local-instance-only]
---

# `docker exec <gitlab> ruby` 在 omnibus 容器里找不到 ruby：读源码用 `docker cp`/`awk`，跑 Ruby 用 `gitlab-rails runner`

**主张**：GitLab omnibus 容器（本会话是 `gitlab`，18.11.12）的 `docker exec` PATH 里**没有 `ruby`**：`docker exec gitlab ruby -e '...'` 直接失败并报 `exec: "ruby": executable file not found in $PATH`。要核实容器内的 Ruby 实现，有两条可行路径——**只读**：`docker cp gitlab:/opt/gitlab/embedded/service/gitlab-rails/<path> <宿主机目录>` 后在宿主机 `rg`，或 `docker exec gitlab awk/grep` 直接取片段；**要执行 Ruby 逻辑**：用 `gitlab-rails runner`（本会话用它成功建了项目），而不是 `ruby`。

**为什么**：omnibus 把 Ruby 装在 `/opt/gitlab/embedded` 下，非登录 `docker exec` 不会加载 omnibus 的 PATH，于是 `ruby` 不可见；但 `gitlab-rails runner` 是容器自带入口，会带上 Rails 环境。误以为"容器里当然有 ruby"的代价是本会话那次失败——它是为读 `CreateService` 源码而发的，失败后改走 `awk` 与 `docker cp` 才拿到同一段实现。

**证据（切片命令 ↔ 结果）**：

1. 失败：`docker exec gitlab ruby -e 'file="/opt/gitlab/embedded/service/gitlab-rails/app/services/projects/create_service.rb"; File.foreach(file)...'` → `✗ OCI runtime exec failed: exec failed: unable to start container process: exec: "ruby": executable file not found in $PATH`。
2. 同一目标改用 awk（可行）：`docker exec gitlab awk 'NR<=210 && (/class CreateService/ || /def (initialize|execute)/ || ...)' ...` → 打印 `4: class CreateService < BaseService`、`10: def initialize(user, params)`、`16: @initialize` 等真实行。
3. 读多份服务源码改用 `docker cp`：`dir=$(mktemp -d ...); for rel in lib/api/...; do ... docker cp gitlab:/opt/gitlab/embedded/service/gitlab-rails/...` → `Read-only service sources: /var/folders/.../prism-gitlab-services...`，随后本地 `rg -n -A21 -B3 'def build_merge_params|def source_matches\?'` 拿到 `merge_service.rb` 片段。
4. 执行 Ruby 用 runner：`docker exec -i gitlab gitlab-rails runner - <<'RUBY' ... Projects::CreateService ...` → `{"id":3,"path":"root/prism","visibility":"private","empty":true,"created":true}`。

**边界 / 反例**：

- 这是 omnibus 镜像 exec PATH 的行为，换镜像/换版本前先 `docker exec <容器> command -v ruby` 复核；镜像里带 `ruby` 的 GitLab 部署（源码安装 / 官方非 omnibus）不适用。
- `gitlab-rails runner` 跑的是 Rails 应用环境（能拿到模型与 Service），**不是**通用 ruby 解释器；内联脚本文本里含中文时会踩编码错，脚本要走 stdin（见 related）。
- `docker cp` 只拷贝、不执行，适合读源码；不要把从容器拷出的代码当成"正在运行的版本"来断言——同一路径在容器升级后会变，读时记录容器版本（本会话是 18.11.12）。
- `awk`/`grep` 走 exec PATH，是可用命令；但也只能读文本，不能替代 runner 执行。

**失败信号（未来命中即该想起本条）**：

- 你在 `docker exec ... ruby` 上收到 `exec: "ruby": executable file not found`，正准备得出"容器坏了/镜像不完整"的结论。
- 为了读一段 GitLab 服务实现，你在尝试把整个 `gitlab-rails` 目录挂载出来，而不是 `docker cp` 单个文件。
- 想跑 Ruby 改数据时先想到 `ruby`，而不是 `gitlab-rails runner`。
