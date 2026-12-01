---
id: credentialed-upload-script-fault-injection-local-stub
type: playbook
status: validated
scope: global
domain: scripting
tags: [upload-script, fault-injection, credentials, bash32, package-registry, exit-code]
triggers:
  - "写/改一个带凭据的上传脚本（制品库、包仓库、对象存储）准备交付"
  - "只在真机上跑成功路径就认为脚本可用（失败信号）"
  - "上传中途失败后脚本仍继续 PUT，或临时令牌没撤销（失败信号）"
  - "脚本要在 macOS 自带 /bin/bash 3.2 上跑，却只用 PATH 里的新版 bash 测过"
  - "想断言‘令牌错误时失败即停’却拿不出退出码与请求次数"
created: 2026-10-24
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:a378de45-befc-4a97-8b28-bc28aba72832
last_verified: 2026-10-24
superseded_by: null
schema_version: 1
related: [gitlab-api-token-from-git-credential-fill, bash-pipe-exit-code-needs-pipestatus, bash32-declare-a-date-subscript-octal-error]
---

# 带凭据的上传脚本：用本地假服务器把失败路径逐条造出来，再在 bash 3.2 上复跑

## 主张

上传脚本的正确性不能只在真机成功路径上验证。用本地假 HTTP 服务器逐条造失败：令牌错、上传中途失败、仓库内容损坏、密码留空，并对每条断言**退出码 + PUT 次数 + 临时令牌是否撤销 + 是否发出请求**；同一套测试再用目标机自带的 `/bin/bash` 3.2 跑一遍。本次 9 条全部通过后才做真实上传。

## 为什么

真机制品库上无法安全复现 401 和半途断流；而这两种情况正是脚本最容易“看起来成功”的地方：

- 失败后继续 PUT 会在仓库里留下半包；
- 临时令牌不撤销会留下可用凭据；
- 空密码如果不早退，会带着空凭据发请求。

这些都不是“脚本返回 0/非 0”能单独覆盖的，必须断言副作用。macOS 自带 bash 是 3.2，脚本在开发者 PATH 里的新版 bash 下通过不代表交付机上能跑。

## 证据（切片命令 ↔ 结果）

- 令牌正确：`1 令牌正确 退出码 0 | PUT 2 次 | 校验通过: True | 两个文件一致: 2 2`。
- 令牌错误：`2 令牌错误 退出码 22 | PUT 1 次（应只有 1 次，失败即停）| 看到 401: True`。
- 仓库内容损坏：`3 仓库内容损坏 退出码 1`。
- 中途失败与空密码：`8 上传中途失败 退出码 22 | 仍撤销了临时令牌: True`；`9 密码留空 退出码 1 | 没有发出任何请求: True`；汇总 `全部通过`。
- 解释器覆盖：`语法检查通过（含 macOS 自带的 /bin/bash 3.2）` + `bash = GNU bash, version 3.2.57(1)-release`，随后同一套用例全部通过。
- 真机收尾：上传后用服务端 API 回读文件大小与 sha256 与本地一致，而不是只看脚本打印“成功”。

## 边界 / 反例

- 假服务器只覆盖状态码/响应体契约，不覆盖制品库的包去重、权限模型、反向代理与超时；真实上传仍要跑一次并回读校验。
- “临时令牌仍被撤销”只对采用临时令牌的实现成立；本次后来改成直接传 `PRIVATE-TOKEN`（`没有换临时令牌: True`），这条断言就不再适用，要按实现调整。
- 断言 PUT 次数依赖假服务器记录的请求数；若脚本内部有重试，需要把重试策略也算进期望值。
- 只在 macOS 上验证了 bash 3.2；Linux 的 bash 4/5 与 `set -u`/`pipefail` 组合仍需各自复跑。
