---
id: nvim-mermaid-buffer-png-vs-display
type: lesson
status: validated
scope: global
domain: nvim
tags: [mermaid, snacks.image, image, nvim-socket, remote-expr, debugging]
triggers:
  - "nvim 里 mermaid 或图片显示不出来，用户屏幕上看不到"
  - "要判断图片问题是渲染失败还是终端显示失败（失败信号：只查插件配置靠猜）"
  - "需要通过 live nvim socket 读 buffer 里的图像占位符 / extmark"
  - "mmdc 能渲染同一份 Markdown，但 nvim 里看不到图（失败信号）"
  - "怀疑 mermaid 语法或 snacks.image 配置，手上没有图是否已生成的证据"
created: 2026-12-07
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24e4d-c813-70a6-8dc1-78def54d9ac4
last_verified: 2026-12-07
superseded_by: null
schema_version: 1
related: [debug-nvim-lsp-via-live-server-socket, nvim-remote-expr-multiline-lua-via-file]
---

# nvim 里 mermaid 不显示：先确认 buffer 里是不是已经有 PNG

## 主张

用户报「nvim 里 mermaid 图显示不出来」时，先连到正在运行的 nvim 实例，读 buffer 里的图像占位符。若 mermaid 块已经带 PNG 字节（本次 4 个块中，Block 1 解出 784×628 RGBA PNG），说明 `mermaid → 图片` 的渲染链路至少已经跑通，故障更可能在显示层（终端图形协议 / 占位符定位 / 窗口），不应继续只围着 mermaid 语法或 snacks.image 配置打转。

## 证据（2026-12-07 会话）

1. 定位活实例的 socket：`${TMPDIR}/nvim.$USER/*/nvim.<pid>.0`，本次为 `.../nvim.44812.0`。
2. 通过该 socket 读 live buffer，输出：

```
Found 4 actual Mermaid blocks in the live buffer
Block 1: PNG image data, 784 x 628, 8-bit/color RGBA, non-interlaced
```

3. 同一份 `plan.md`（31729 bytes）里确有 4 个 ` ```mermaid ` 块（39、111 行等）。
4. 独立用 `mmdc` 渲染同一文件：`Found 4 mermaid charts`，4 张全部 ✅ —— 语法层也排除。

即：源文件有 4 个 mermaid 块，live buffer 里找到 4 个块且已确认其中解出 PNG。屏幕上看不到，不等于没渲染。

## 为什么

「不显示」至少有三层独立故障：① mermaid 语法错；② 渲染器没出图；③ 终端没把图/占位符画出来。buffer 里能解出 PNG 字节，说明第②层至少对部分块已通过；没有这一步，只能靠猜配置，容易在语法和插件参数上反复试错。

## 规则 / 边界

- 先分层再修：读 buffer 占位符 → 有 PNG 就查显示层；没有图像数据再查 snacks.image / mermaid 渲染器。
- 反向结论同样成立：如果占位符只有文本、没有图片字节，才该怀疑渲染链路。
- 本会话切片只证明了「buffer 中已有 PNG」这一层，没有给出最终显示层根因；本条目只主张诊断顺序，不主张某个终端配置就是元凶。
