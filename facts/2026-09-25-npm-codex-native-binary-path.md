---
id: npm-codex-native-binary-path
type: fact
status: validated
scope: global
domain: codex-cli
tags: [codex, npm, binary-path, homebrew, macos]
triggers:
  - "which codex 找不到但 ~/.codex 目录存在（失败信号：以为装过）"
  - "要定位 npm 版 @openai/codex 的原生二进制做 strings/分析"
  - "按 node_modules/@openai/codex/vendor/*/codex 找二进制，glob 无匹配（失败信号）"
  - "npm install -g @openai/codex 后要确认装到了哪里、二进制多大"
created: 2026-09-25
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:54b04891-6e0b-441b-ad9c-7019e8ec2ad9
last_verified: 2026-09-25
superseded_by: null
schema_version: 1
related: []
---

# npm 版 codex：wrapper 在 /opt/homebrew/bin，原生二进制在平台子包 vendor 路径

**主张**：Homebrew npm 下 `npm install -g @openai/codex@latest` 装出 wrapper `/opt/homebrew/bin/codex`（codex-cli 0.156.1），真正的原生二进制约 238 MB，位于 `node_modules/@openai/codex/node_modules/@openai/codex-darwin-arm64/vendor/aarch64-apple-darwin/bin/codex`。直觉路径 `@openai/codex/vendor/*/codex` 不存在。

## 证据（命令 ↔ 结果）

- `which -a codex` → `codex not found`；`ls -la ~/.codex` 却有内容（52 项）——配置目录存在 ≠ 命令已安装
- `ls -la /opt/homebrew/bin/codex ~/.bun/bin/codex /usr/local/bin/codex` → 均 `No such file or directory`
- `npm install -g @openai/codex@latest` → `changed 2 packages in 2m`；`which codex` → `/opt/homebrew/bin/codex`；`codex --version` → `codex-cli 0.156.1`
- `ls /opt/homebrew/lib/node_modules/@openai/codex/vendor/*/codex` → `(eval):1: no matches found`
- `ls -d /opt/homebrew/lib/node_modules/@openai/codex/node_modules/@openai/*/` → `平台包: .../codex-darwin-arm64/`；候选二进制 `.../vendor/aarch64-apple-darwin/bin/codex`
- `wc -c` 该二进制 → `238138912`

## 边界

- 路径随平台（darwin-arm64）与版本（0.156.1）变化；换机器按平台包名（`codex-<os>-<arch>`）重新定位。
- 安装耗时可观（本会话 `2m`），别把慢当成卡死。
