---
id: env-survey-compound-command-timeout-loses-all-facts
type: lesson
status: candidate
scope: global
domain: claude-code
tags: [claude-code, bash-tool, timeout, background-task, environment-probe, facts-gathering]
triggers:
  - "一条命令里同时采集 uname/sw_vers/sysctl 内存/df 磁盘/docker 状态，做部署前的环境勘察"
  - "命令返回 Command did not complete within its 120s timeout and was moved to the background（失败信号）"
  - "环境勘察跑完却一个事实都没拿到，部署方案里还要重新补磁盘余量/局域网地址/内存这些数（失败信号）"
  - "打算把同一条超时的长复合探测命令原样再发一遍"
  - "要给部署方案一次凑齐本机事实（架构、内存、磁盘余量、Docker VM 设置）"
created: 2026-10-19
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:2cf6ad77-bb61-4e69-909f-3c4986636956
last_verified: 2026-10-19
superseded_by: null
schema_version: 1
related: [claude-code-bash-timeout-background-task-output-path]
---

# 多项环境勘察串成一条命令：一环卡住，整批事实归零

**主张**：把「架构 + 系统版本 + 内存 + 磁盘 + docker」这类互不依赖的事实采集串成一条命令发送，只要其中一环慢到吃满工具 120s 上限，整条命令被转后台，**前面已经跑完的 df/uname/sysctl 输出也一并拿不到**；应拆成单项小命令逐条取证，可能慢的项单独限时（或单独后台跑后再读它的 `tasks/<id>.output`），不要为凑齐一份清单而把全部探测器串在一条命令里。

**为什么**：这条命令的失败模式不是「某项返回错」，而是「整条被掐断 + 输出只在后台文件里」——失败是**批量的**，重发同一串也只是再赌一次同样的超时，等于把一次勘察变成两次零收益。而单项命令的失败面只有自己：`df`、`docker manifest inspect` 这种单发都正常返回，混进长串里却会一起消失。

**证据（切片命令 ↔ 结果）**：
- 同一条复合探测被发了两次：`$ uname -m; sw_vers | tr '\n' ' '; echo; sysctl -n hw.memsize | awk '{printf "RAM: %.1f GB\n", $1/1073741824}'; df -h / | tail -1; echo "--- docker ---"` → `Command did not complete within its 120s timeout and was moved to the background (ID: bohgv0jtu). Output is being writte…`（两条记录结果完全相同）。
- 后续拆成单项后能拿到事实上：`$ echo "--- disk ---"; df -h / /System/Volumes/Data 2>/dev/null | awk 'NR==1 || /\//'; echo "--- network ---"; for i in en0 en1 en2; …` → `Filesystem Size Used Avail Capacity … /dev/disk3s3s1 460Gi 10…`；`$ docker manifest inspect gitlab/gitlab-ce:latest …` → `mediaType: application/vnd.oci.image.index.v1+json platform: linux amd64 … digest: sha256:a8493…`。
- 反向佐证「事实确实丢了」：会话末条 assistant 仍在写「先补三项本机事实，再给具体方案：磁盘余量、局域网地址、Docker VM 内存设置」——即前面的勘察没有留下可用结论，这些数要重新采。
- 另一条命令拿到过 `--- docker disk --- … Images 2 1 12.5GB`，说明 docker 侧当时是可用的。

**边界/反例**：
- 切片把超时命令预览截断在 `echo "--- docker ---"`，**无法定位究竟是哪个成员挂住**（df/uname/sysctl 本身在别的命令里都秒回）；本条只主张「成串发送 → 整批丢」这个可观测事实，不主张「docker 命令会挂」。
- 两次超时记录里的后台任务 ID 都是 `bohgv0jtu`，切片无法区分「两次独立转入后台」还是「同一条提示被重复记录」；因此只把它当「两次尝试都没换来事实」的证据，不当「同一 ID 可复用」的证据。
- 拆成单项会多花几次工具调用；当事实确实只有一项、或该项已知很慢时，直接单发/加超时上限更省，本条不是要求永远禁止 `;` 串联。
