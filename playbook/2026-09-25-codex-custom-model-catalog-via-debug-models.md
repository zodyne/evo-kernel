---
id: codex-custom-model-catalog-via-debug-models
type: playbook
status: validated
scope: global
domain: codex-cli
tags: [codex, model-catalog, debug-models, config-toml, third-party-gateway]
triggers:
  - "给 Codex CLI 加非 OpenAI 模型/第三方网关模型，不知道 config.toml 模型字段怎么写"
  - "想查 codex 内置模型目录的完整字段 schema，不想照着文档手写"
  - "codex debug models 刷新目录失败或拿不到 bundled 目录（失败信号）"
  - "自定义 model catalog 字段缺失导致 config.toml 加载报错（失败信号）"
  - "需要从某个宿主模型条目克隆 context_window 等字段再改成目标模型"
created: 2026-09-25
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:54b04891-6e0b-441b-ad9c-7019e8ec2ad9
last_verified: 2026-09-25
superseded_by: null
schema_version: 1
related: []
---

# 用 `codex debug models` dump 模型目录，再克隆条目加自定义模型

**主张**：Codex CLI 的模型目录有几十个字段（`context_window` 等），别凭文档手写。`codex debug models` 把原始目录直接渲染成 JSON；`--bundled` 可跳过联网刷新、只用二进制内置目录。加非 OpenAI 模型的做法：dump 目录 → 挑一个 donor 条目 → 整份克隆字段（本会话克隆 `gpt-daybreak-red-latest`，保留 40 个字段）→ 改成目标模型。

## 证据（命令 ↔ 结果，codex-cli 0.156.1）

- `codex debug --help` → `Commands: models Render the raw model catalog as JSON`
- `codex debug models --help` → `--bundled Skip refresh and dump only the bundled catalog shipped with this binary`
- `CODEX_HOME="$S/codex-ds" codex debug models > "$S/models.json"` → 写出 604628 字节 JSON，顶层键是 `{'models'…}`（不是裸数组）
- `CODEX_HOME="$S/codex-ds" codex debug prompt-input "hi" > "$S/prompt.json"` → 20118 字节、3 项（截断处显示首项类型以 `di…` 开头）
- 克隆脚本（读 models.json 写 deepseek-catalog.json）→ `供体: gpt-daybreak-red-latest context_window= 372000 max= 372000 保留字段数: 40`，写出 `deepseek-catalog.json`
- 使用自定义 catalog 时实际发出的 instructions 走 developer role：`role=developer 字符=7399 开头='<skills_instructions>\n## Skills…'`

## 边界

- 全部在 codex-cli 0.156.1 上观测；目录 schema 随版本可能变，复现前重新 dump。
- 本会话没有系统验证不带 `--bundled` 时的失败模式，只确认了该 flag 的语义来自 `--help`。
- 克隆 donor 保证字段齐全，但窗口/价格等值必须按目标模型改掉，不能照抄。
