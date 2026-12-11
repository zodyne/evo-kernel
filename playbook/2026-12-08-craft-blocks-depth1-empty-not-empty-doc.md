---
id: craft-blocks-depth1-empty-not-empty-doc
type: lesson
status: validated
scope: global
domain: craft
tags: [craft, mcp, blocks, search, import-verification, false-negative]
triggers:
  - "Craft blocks get <doc-id> --depth 1 返回 EMPTY，怀疑导入失败或文档被清空（失败信号）"
  - "readback 脚本报 direct_blocks=0，但明明刚往这篇 Craft 文档写过内容"
  - "要确认 Craft 文档里到底有没有某段内容，手上只有 doc id"
  - "Craft 导入/更新后需要只读验证，又不想加载全文"
created: 2026-12-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24f04-dfbb-72e5-a4dc-80e087fb0611
last_verified: 2026-12-08
superseded_by: null
schema_version: 1
related: [craft-blocks-get-50-block-pages-output-cap, craft-api-block-insert-chunking]
---

# Craft `blocks get --depth 1` 返回 EMPTY / `direct_blocks=0`：不能据此判定文档为空

## 主张

对一篇确实有内容的 Craft 文档，`blocks get <doc-id> --depth 1 --format json` 可能返回 **EMPTY**，
readback 脚本也会报 `direct_blocks= 0`；这不等于「文档是空的」或「导入失败」。
要验证内容在不在，先用 `search --document <doc-id>` 查已知锚点（不加载全文），
再用更深的 `blocks get` 看结构。**depth 1 只回答「根下有没有直接子块」，不回答「文档有没有内容」。**

## 为什么

`--depth 1` 只取根的**直接子块**；如果正文被放在容器块里、或写入路径把内容挂到了更深层级，
根的直接子块数就是 0，序列化出来就是 `EMPTY`（这两条是候选解释，切片未隔离验证）。
把「读不到」当成「没写进去」，会触发重复导入/重复创建文档——本次就先后出现了
「结论:未找到,导入未得到验证」与后面的 `direct_blocks= 0`，直到用 `search --document` 才确认内容其实在。

## 证据（切片命令 ↔ 结果）

- 先有一次 112,829 字节的交接：
  `Handed off 112829 UTF-8 bytes from Prism-Workflow-Architecture.md to the verified Craft Prism folder. Awaiting remote ve…`
- depth-1 读取返回空：
  ``**EMPTY**  The read command that succeeded: blocks get a3aeae98-3fe3-e5b0-23fd-a0ad71825414 --depth 1 --format json``
- readback 脚本同样把直接子块数当判据：
  `✗ Verified Craft page: Prism-Workflow-Architecture root= a3aeae98-3fe3-e5b0-23fd-a0ad71825414 direct_blocks= 0 Craft paylo…`
- 同一个 doc id 用 search 验证，命中两个锚点：
  `**结论:两项都命中,都在目标文档里。** 我用 Craft 的 search --document a3aeae98-3fe3-e5b0-23fd-a0ad71825414 查了,没有加载全文。再用 blocks get --de…`

## 边界 / 反例

- 切片只证明「depth 1 为空但 search 能命中」这个组合，**没有**证明原因一定是「内容在容器块/更深层级」；
  该机制是解释候选，不是本条的硬结论。
- `search --document` 命中的是文本锚点，不证明结构完整（块类型、层级、顺序仍需更深 `blocks get` 或分页校验）。
- 反过来：depth 1 有内容时可以直接判定「根下有直接子块」，但不能据此判定全文完整。
- 同一次会话里还有另一类空结果（`blocks get --help` 无分页参数、单页超出输出上限），不要和本条混为一谈。
