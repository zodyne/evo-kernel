---
id: craft-mermaid-native-beautifulmermaid
type: lesson
status: validated
scope: global
domain: mermaid
tags: [craft, mermaid, beautiful-mermaid, swift, renderer, macos]
triggers:
  - "Craft 里的 mermaid 图与 mmdc / mermaid.js 渲染结果不一致"
  - "要复现 Craft 的 mermaid 布局 / 字号 / 换行，找本地渲染器"
  - "Craft.app 二进制里出现 BeautifulMermaid / MermaidRenderer 符号"
  - "要选 beautiful-mermaid-swift 的版本与依赖（elk-swift）"
  - "想确认 Craft 到底用哪个 mermaid 渲染器（失败信号：只按 mermaid.js 假设）"
created: 2026-12-07
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24e4d-c813-70a6-8dc1-78def54d9ac4
last_verified: 2026-12-07
superseded_by: null
schema_version: 1
related: [mmdc-markdown-rewrite-to-image-links]
---

# Craft 的 Mermaid 由原生 Swift 渲染器 BeautifulMermaid 完成

## 主张

Craft.app 的 mermaid 渲染链路里有内嵌的原生 Swift 渲染器 BeautifulMermaid：二进制含 `BeautifulMermaid`、`MermaidRenderer`、`MermaidDiagram`、`preparedMermaidDiagram` 等符号，对应 lukilabs 的实现（npm `beautiful-mermaid` 1.1.3 同源；Swift 包 `beautiful-mermaid-swift` 最新 1.0.4）。因此用 mmdc 校对 Craft 里的图时，不要假设两者像素级一致：mmdc 只能验证 mermaid 语法与大致结构；要复现 Craft 的渲染，直接用 `beautiful-mermaid-swift` 1.0.4 在本地跑。

## 证据（2026-12-07 会话）

1. 在 Craft 可执行文件里扫符号：

```
$ LC_ALL=C strings -a /Applications/Craft.app/Contents/MacOS/Craft | rg -i ...
BeautifulMermaid MermaidRenderer BeautifulMermaid BeautifulMermaid
...
MermaidRenderer MermaidDiagram MermaidDiagramView preparedMermaidDiagram
```

2. 上游信息：`npm view beautiful-mermaid` 返回 `1.1.3`，repo 为 `github.com/lukilabs/beautiful-mermaid`；`beautiful-mermaid-swift` 的 release 列表含 `1.0.4	2026-04-27`。
3. 本机 Swift 6.2.1；拉取 `beautiful-mermaid-swift` 1.0.4 + `elk-swift` 建 Probe，`swift run` 编译链接成功（`[499/501] Link`），对用例输出 PNG/SVG。

## 规则 / 边界

- 「Craft 里长这样」不能拿 mermaid.js 的结果当唯一参照；需要排版级复现时用同源 Swift 渲染器。
- `strings` 只能证明 Craft 链接了 BeautifulMermaid，不能锁定它内置的具体版本；Craft 升级后应重新扫符号确认。
- 如果任务只是验证 mermaid 语法是否合法，mmdc 仍是最快的门，不必上 Swift 构建。
- 该 Swift 包依赖 `elk-swift`，离线/受限网络环境要先备好依赖。
