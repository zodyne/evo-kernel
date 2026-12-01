---
id: hermes-fresh-install-gateway-manual-not-service
type: fact
status: validated
scope: global
domain: llm-tooling
tags: [hermes, gateway, launchd, service, reinstall]
triggers:
  - "重装/全新安装 hermes 后以为 gateway 会开机自启（失败信号：重启后端口无人监听）"
  - "launchctl list 里找不到 hermes 服务，但 hermes gateway status 说正在运行"
  - "hermes gateway status 打印 Running manually, not as a system service"
  - "要把手动跑的 hermes gateway 改成 launchd 常驻服务"
  - "从旧 hermes 安装迁移开机自启配置（旧归档里有 ai.hermes.gateway.plist）"
created: 2026-10-29
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:32ee45cd-5448-45de-bba1-08a8290736fe
last_verified: 2026-10-29
superseded_by: null
schema_version: 1
related: [launchd-agent-retire-bootout-archive-remove-plist, claude-auto-classifier-blocks-launchd-persistence]
---

# 全新安装的 hermes 不会注册 launchd 服务：gateway 是手动进程

**主张**：`install.sh` 装完 hermes 后，gateway 以**手动后台进程**运行，没有对应的 launchd job。本次重装后 `launchctl list | rg -i hermes` → `no hermes launchd service`，`ls ~/Library/LaunchAgents | rg -i hermes` → `no hermes plist`，而 `hermes gateway status` 明确打印 `✓ Gateway is running (PID: 27406) (Running manually, not as a system service)`，并给出 `To install as a service: hermes gatew…`（切片在此截断）。对照：被退役的旧运行时归档里列有 `ai.hermes.gateway`、`ai.hermes.watchdog` 两个 launchd 服务（`~/.hermes/retired-runtime-20261027/README.md` 与同名 plist 文件）。

**为什么**：安装器只负责装 CLI/依赖并起一个当前可用的 gateway；「注册为 launchd 服务」是显式动作（`gateway status` 自己就会提示该子命令）。因此重装后若期待「关机重启仍然有 gateway」，必须在装完后额外装服务；否则登出/重启后进程不会回来（机制推断：手动进程不归 launchd 管，本次未做重启验证）。

**边界 / 反例**：

- 只验证了这台机器、这一次全新安装（v0.22.5 darwin-arm64）。旧安装为什么有 plist 属于历史配置，不能反推「安装器曾经自动注册过服务」。
- 切片里「安装为服务」的具体子命令被截断（只看到 `hermes gatew…`）；执行前用 `hermes gateway --help` 确认，别照抄半截命令。
- `gateway status` 说 running 只证明该时刻进程在，不证明 launchd 已托管——两者必须分开查（`launchctl list` / `LaunchAgents`）。

**证据（本会话切片，命令 ↔ 结果）**：

- `$ launchctl list 2>/dev/null | rg -i hermes || echo "no hermes launchd service"; echo "=== agents ==="; ls ~/Library/LaunchAgents 2>/dev/null | rg -i hermes` → `no hermes launchd service === agents === no hermes plist === processes === 27406 /Users/zodyne/.hermes/tools/python-3.14…`。
- `$ ~/.local/bin/hermes gateway status 2>&1 | head -30` → `✓ Gateway is running (PID: 27406)   (Running manually, not as a system service)   To install as a service:   hermes gatew…`。
- `$ cat ~/.hermes/retired-runtime-20261027/README.md` → `# hermes 运行时退役归档（2026-10-27） … - launchd：ai.hermes.gateway、ai.her…`（旧运行时确实有两个 launchd 服务，本次新装没有）。
