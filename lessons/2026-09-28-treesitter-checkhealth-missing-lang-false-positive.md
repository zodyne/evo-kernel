---
id: treesitter-checkhealth-missing-lang-false-positive
type: lesson
status: candidate
scope: global
domain: nvim
tags: [nvim-treesitter, checkhealth, parser, 误报, snacks]
triggers:
  - "checkhealth 报 Missing Treesitter languages（css/html/latex/markdown 等）"
  - "体检说 parser 缺失，但高亮/折叠实际正常（失败信号）"
  - "准备按 checkhealth 输出去装 parser 或改配置之前"
  - "nvim-treesitter 注册表查询与实际 get_parser 结果对不上"
created: 2026-09-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:a84bc6ec-4c91-4232-ad54-913dee7f7bbc
last_verified: 2026-09-28
superseded_by: null
schema_version: 1
related: []
---

# checkhealth 的 Missing Treesitter languages 可能是误报，用 get_parser 实测再下结论

## 主张

这份 nvim 配置的 `:checkhealth` 报 `Missing Treesitter languages: css, html, latex, markdown_inline, markdown`，但实际调用 `require("nvim-treesitter").get_parser("markdown")` 能取到 parser，且能成功 `start()`（高亮 ok）——「体检说缺失」与「实际不可用」不是一回事。在依据 checkhealth 去装 parser / 改配置 / 写审查结论之前，先用 get_parser 对具体 filetype 做一次实测；并且注意 checkhealth 的结论来自注册表查询（切片里看到 snacks health 的相关实现），注册表状态与运行时可用性可能不一致。

## 为什么

`get_installed()` 共 13 个 parser，配置要求的 11 个逐一核对都能对上；缺的是注册/查询路径上的可见性，不是 parser 文件本身。切片里的原话是「用 get_parser 实际取一次（比 checkhealth 的注册表查询更硬）」。

## 边界

- 切片只展示了 snacks health 判定逻辑的开头（`if ...`），误报的确切来源（注册表刷新时机、runtimepath、snacks health 的判定条件）未定论；不要写成「checkhealth 一定误报」。
- 本条只说明「单一 checkhealth 输出不足以下结论」，不覆盖真正缺 parser 的情形。

## 证据（切片命令 ↔ 结果）

- `:checkhealth` 提取 → ``` `css`, `html`, `latex`, `markdown_inline`, `markdown` ``` 与 `⚠️ WARNING Missing ...`
- `require("nvim-treesitter")` 检查 → `get_installed() 共 13 个`，配置要求的 11 个逐一核对（`vim ✓ lua ✓ vimdoc ✓ ...`）
- `get_parser` 实测 → `markdown get_parser ok=true parser=true start(高亮) ok=true`
- `grep -rn "Missing Treesitter" -B 12 .../snacks/health.lua` → 判定逻辑位置（实现全文未落切片）
