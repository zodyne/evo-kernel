---
id: mmdc-markdown-rewrite-to-image-links
type: lesson
status: validated
scope: global
domain: mermaid
tags: [mmdc, mermaid, markdown, png, craft, import]
triggers:
  - "要把含 mermaid 的 Markdown 导入 Craft 或不支持 mermaid 的编辑器"
  - "mmdc 输出 .md 后发现 mermaid 代码块变成图片链接（失败信号）"
  - "需要把 mermaid 预渲染为 PNG 且保留文档结构"
  - "移动 mmdc 生成的 markdown 后图片裂开（失败信号：链接是 ./doc-N.png）"
  - "要在导入前控制 mermaid 图的缩放和像素宽度"
created: 2026-12-07
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24e4d-c813-70a6-8dc1-78def54d9ac4
last_verified: 2026-12-07
superseded_by: null
schema_version: 1
related: [craft-mermaid-native-beautifulmermaid]
---

# mmdc 输出到 .md 会把 mermaid 围栏换成图片链接

## 主张

`mmdc -i doc.md -o out/doc.md -e png` 不是「渲染成图但保留 mermaid 代码块」，而是把每个 ` ```mermaid ` 围栏替换成 `![diagram](./doc-N.png)`，并在输出目录生成对应 PNG。用它可以把含 mermaid 的 Markdown 预处理成「任何编辑器都能显示」的版本（例如导入 Craft）。

## 证据（2026-12-07 会话）

渲染：

```
$ mmdc -i "$PWD/plan.md" -o "$d/official/plan.md" -e png -s 2 -w 1600
Found 4 mermaid charts in Markdown input
  ✅ ./plan-1.png
  ✅ ./plan-2.png
  ✅ ./plan-3.png
  ✅ ./plan-4.png
```

输出 Markdown 的链接（原 mermaid 围栏已被替换）：

```
39:![diagram](./plan-1.png)
114:![diagram](./plan-2.png)
132:![diagram](./plan-3.png)
162:![diagram](./plan-4.png)
```

同一输入先用 `-e svg` 渲染也得到 4/4 成功，说明这 4 个块语法本身没问题。

## 规则 / 边界

1. 需要保留可编辑 mermaid 源码时，不要把输出写成 `.md`；另存一份原始 Markdown。
2. 图片链接是相对输出目录的 `./doc-N.png`，移动 md 时必须连图片一起搬，否则图片裂开。
3. `-s`（缩放）和 `-w`（宽度）决定导入后的清晰度/版式；本次用 `-s 2 -w 1600`，按目标编辑器宽度调整。
4. 该改写只覆盖「输入/输出都是 Markdown」的路径；本次单文件 `.mmd` 渲染的输出命名是 `text.md` + `assets/diagram-N.png`，与批量路径的 `./doc-N.png` 不同。
