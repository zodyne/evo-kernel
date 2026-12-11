---
id: craft-appintents-metadata-enumerate-shortcuts
type: lesson
status: validated
scope: global
domain: macos-automation
tags: [macos, appintents, shortcuts, craft, app-bundle, metadata]
triggers:
  - "想确认某个 macOS app（Craft 这类）到底暴露了哪些 Shortcuts / AppIntents 动作，手头没有对应文档"
  - "要脚本化调用某个 app 的 AppIntent，不确定动作名和参数名（失败信号：按 UI 文案猜 intent 名）"
  - "app bundle 里出现 Contents/Resources/Metadata.appintents/extract.actionsdata，想知道它能不能直接读"
  - "官方 help 站点只写功能、不列 Shortcuts 动作清单（失败信号：翻完文档仍列不出动作名）"
  - "给文档类 app 做自动化，先要盘点可编程接口面（URL scheme / AppIntents / API）"
created: 2026-12-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24630-ed37-72ee-9f1e-88a7632f3152
last_verified: 2026-12-08
superseded_by: null
schema_version: 1
related: [craft-support-docs-md-suffix-llmstxt, craft-ax-tree-exposes-no-document-controls]
---

# 想列某 macOS app 的 Shortcuts 动作：直接读 app bundle 里的 `Metadata.appintents/extract.actionsdata`

## 主张

盘点一个 macOS app 的 AppIntents / Shortcuts 动作面，不必翻文档或靠 UI 猜：app bundle 内的
`Contents/Resources/Metadata.appintents/extract.actionsdata` 是一份可解析的 JSON，分区里直接列出
intent 名与其参数名。Craft 3.7.3 实测该文件是 ASCII 文本（行很长），
`json.load` 后顶层分区含 `actions` / `assistantEntities` / `assistantIntentNegativePhrases` /
`assistantIntents` / `autoShortcutProviderManifest…`，`actions` 下能读出形如
`AddSubpageToDocumentAppIntent: workspace, document, title, content, images, insertPosition, openDocument`
的「动作 → 参数」清单。

## 为什么

AppIntents 元数据是系统用来把 app 动作暴露给 Shortcuts / Siri 的，随包分发，天然比在线文档更全、更贴当前安装版本。
用它可以在写自动化之前先确认"这个动作存不存在、参数叫什么"，避免按产品文案猜 intent 名或去逆向二进制。

## 证据（切片命令 ↔ 结果）

- `f=/Applications/Craft.app/Contents/Resources/Metadata.appintents/extract.actionsdata; file "$f"; python3 - "$f" …`
  → `…extract.actionsdata: ASCII text, with very long lines (65…`（可直接当文本/JSON 读，非二进制 plist）。
- 同文件 `json.load` 后打印顶层键
  → `Metadata sections: actions, assistantEntities, assistantIntentNegativePhrases, assistantIntents, autoShortcutProviderMan…`。
- 遍历 `actions` 打印 intent 名 + 参数
  → `AddSubpageToDocumentAppIntent: workspace, document, title, content, images, insertPosition, openDocument`，
  紧接 `AddToDocumentAp…`（同类动作成组出现）。
- 旁证：`find /Applications/Craft.app/Content…` 也把 AppIntents 相关 bundle 资源列了出来
  （`AppIntents public bundle resources (names only): /Applications/Craft.app/Contents/PlugIns/CraftWi…`）。

## 边界 / 反例

- 只给**动作名与参数名**，不给语义、默认值或副作用；参数是否必填、取值格式仍要实测或查文档。
- 文件存在与否取决于 app 是否用 AppIntents 且未剥离元数据；纯 AppleScript/URL scheme 的 app 不会有这份清单。
- 元数据随 app 版本漂移（本次为 Craft 3.7.3），跨版本写脚本前应重读，而不是把动作名写死进长期契约。
- 这条只是"怎么枚举"，不代表这些动作能覆盖文档正文的批量读写；GUI/AX 路是否可行另见 related。
