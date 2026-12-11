---
id: macos-fs-watch-recursive-covers-atomic-save
type: lesson
status: validated
scope: global
domain: nodejs
tags: [nodejs, fs-watch, macos, file-watcher, atomic-save, sync]
triggers:
  - "在 macOS 上用 node:fs 的 watch 做目录监听，不确定 recursive:true 是否可靠"
  - "要为本机笔记/文档目录做文件变更同步，准备先引入 chokidar"
  - "编辑器原子保存（写临时文件再 rename 替换）后 watcher 漏事件（失败信号）"
  - "新建子目录后监听不生效（失败信号：只监了顶层目录）"
  - "评估原生 fs.watch 够不够用，想先要一份本机实测结论"
created: 2026-12-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24630-ed37-72ee-9f1e-88a7632f3152
last_verified: 2026-12-08
superseded_by: null
schema_version: 1
related: []
---

# macOS 上 `fs.watch(dir, {recursive:true})` 已能收到子目录新建、原地编辑与原子保存替换

## 主张

在 macOS 15.7.8 + Node v26.7.0 上，`node:fs` 的 `watch(dir, {recursive: true})` 实测能观察到三类变更：
① 子目录新建、② 文件原地编辑、③ 编辑器"临时文件 + rename"式的原子保存替换。
给本机文件夹做同步/监听时，可以先用原生 `fs.watch` 起原型并用断言验证，不必因为"recursive 在 macOS 上不可靠"的旧印象
直接引入 chokidar。

## 为什么

文件同步的可靠性取决于几条写入路径是否都可见，其中"原子保存"（写临时文件再 rename 覆盖）是最容易被 watcher 漏掉的一条。
本次用带断言的探针在真实目录上把子目录新建、原地编辑、原子保存替换都跑了一遍，事件确实到达；
也就是说在这个版本组合下，同步工具可以直接依赖 watcher 收到变更，再靠内容/mtime 去重，而不是先把轮询兜底当成必需品。

## 证据（切片命令 ↔ 结果）

- 探针：`node - <<'JS' … fs.watch(dir, {recursive:true}) … assert …`（脚本内建断言，未通过会非零退出）
  → `v26.7.0 macOS recursive fs.watch: subfolder create, in-place edit and atomic-save replacement observed`。
- 环境侧证：同一会话 `uname -s` → `Darwin`，`sw_vers -productVersion` → `15.7.8`。
- 后续 `cd "$HOME/Dev/craft-doc-sync" && npm test` 也通过，其中一条用例名为
  `create, update via atomic file save, stable document ID, restart dedup…`，与上述"原子保存可见"结论一致。

## 边界 / 反例

- 只证明**目录级**监听 + 一层递归；更深层递归、符号链接目标、网络卷/外接盘未验证。
- 结论绑定 Node v26.7.0 / macOS 15.7.8；换 Node 大版本或换平台要重跑同一探针。
- "能收到事件"≠"事件类型/次数稳定"：一次保存可能触发多条事件，去重仍应基于内容或 mtime，而不是事件计数。
- 探针只覆盖**目录监听 + 一层递归**；单文件监听、更深层递归、符号链接与网络卷均未验证，不要外推。
