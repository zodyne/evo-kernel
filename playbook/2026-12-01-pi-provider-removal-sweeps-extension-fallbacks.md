---
id: pi-provider-removal-sweeps-extension-fallbacks
type: lesson
status: validated
scope: global
domain: pi-harness
tags: [pi, model-fallback, models-json, provider-removal, reference-sweep, ripgrep]
triggers:
  - "从 pi 里移除/停用某个模型 provider（如 glm-coding），准备只改 ~/.pi/agent/models.json"
  - "改完 models.json 后 rg 仍在 extensions/model-fallback/index.ts 命中被删 provider 名（失败信号：DEFAULT_FALLBACKS 还写着它）"
  - "pi --list-models 已看不到某 provider，但扩展/README/selftest 里还有引用（失败信号：死链）"
  - "要确认某 provider 在 pi 配置里彻底移除、没有残留引用"
  - "全树扫 provider 名时命中 models.json.bak-* 备份，分不清哪些是活引用"
created: 2026-12-01
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23079-7e1b-72ec-9e97-b3c22e1f036a
last_verified: 2026-12-01
superseded_by: null
schema_version: 1
related: [pi-fallback-target-must-be-in-model-registry, pi-provider-config-split-models-json-vs-models-store]
---

# 移除 pi 的 provider 不能只删 models.json：扩展里有硬编码的 DEFAULT_FALLBACKS

## 主张

从 pi 移除一个 model provider 时，`~/.pi/agent/models.json` 不是唯一落点：`model-fallback` 扩展把备选模型直接写在 `extensions/model-fallback/index.ts` 的 `DEFAULT_FALLBACKS` 常量里（本例原值是 `glm-coding/glm-5.3-flash` 与 `glm-coding/glm-5.3`），README / selftest 也引用同一 provider。只改 `models.json` 会留下一组指向已删 provider 的死链。正确收尾是：在 `~/.pi/agent` 下用 `rg`（排除 `sessions/`、`npm/`）扫 provider 名 → 逐处判定并清掉活引用 → 以 `DEFAULT_FALLBACKS = []` 且 `rg` 只剩说明性注释为完成判据。

## 为什么

- 任务原话是「把当前 pi agent 的 glm api 移除」，但 `glm|zhipu|bigmodel` 的命中落在 4 个文件：`models.json`、`extensions/model-fallback/index.ts`、`extensions/model-fallback/README.md`、`models.json.bak-20260919-2006`。只按 `models.json` 操作会漏掉扩展里的默认备选。
- `index.ts:31-32` 是代码常量（`DEFAULT_FALLBACKS`），不是注释或文档；它决定主模型失败后往哪切。不清理它，等于把失败路径继续指向已删除的 provider。这个「死链 → 切不动」的机制已在 related 条目里单独立条，这里不重复论证。
- 删除后的残留计数会骗人：`rg` 仍能数到 2 个 `glm` 命中，逐行看才知道两处都在同一行说明注释里（`GLM 已于 2026-12-01 按要求移除`）——判据要看命中是不是常量/配置值，不能只看计数。
- 备份文件 `models.json.bak-*` 同样命中关键词，属于回滚资产，不应跟着改；扫描结果要按「活配置 / 代码常量 / 文档 / 备份」分类。

## 证据（本会话切片，命令 ↔ 结果）

扫描（provider 名散落范围）：

```
$ cd ~/.pi/agent && rg -niI "glm|zhipu|bigmodel" --glob '!sessions/**' --glob '!npm/**' -l . | head -20
  ↳ ./models.json ./extensions/model-fallback/index.ts
    ./extensions/model-fallback/README.md ./models.json.bak-20260919-2006
```

扩展里的活引用（默认备选常量）：

```
$ cd ~/.pi/agent && rg -niI "glm|bigmodel|zhipu" extensions/model-fallback/index.ts ...
  ↳ 31:	{ provider: "glm-coding", id: "glm-5.3-flash" },
    32:	{ provider: "glm-coding", id: "glm-5.3" },
    50:    { "provider": ...
```

清理后复核：

```
$ cd ~/.pi/agent && python3 ...  # 提取 DEFAULT_FALLBACKS 常量
  ↳ const DEFAULT_FALLBACKS: ModelRef[] = [];
    glm refs in index.ts: 2

$ cd ~/.pi/agent && rg -n "glm" extensions/model-fallback/index.ts
  ↳ 30: * 环境里确实有 key 的备选。GLM 已于 2026-12-01 按要求移除（provider `glm-coding` ...

$ cd ~/.pi/agent/extensions/model-fallback && node selftest.mjs 2>&1 | tail -4
  ↳ ✅ 本来就在主模型且成功 → 不动     → none (无错误)  11/11 通过
```

切片尾部的写/改文件清单：`models.json`、`extensions/model-fallback/index.ts`、`extensions/model-fallback/selftest.mjs`、`extensions/model-fallback/README.md`——移除一个 provider 实际动了 4 个文件，其中 2 个在扩展目录。

## 边界

- 只适用于 pi。其他 harness 的 fallback 落点不同（如 hermes 是 `fallback_providers` 配置），不要外推。
- `node selftest.mjs` 的 11/11 只证明转移逻辑没被改坏，**不证明** provider 已删；删除验收要看引用扫描（以及 `pi --list-models` 是否还列出该 provider）。
- 说明性注释里的 provider 名不是残留，不要为「清零」去删掉「已按要求移除」这类记录。
- 本切片里 `grep -r` 直接扫 `~/.pi/agent` 被 bash-guard 拦（「递归扫描代价失控 —— 越出 cwd 的其它项目树」）；`cd` 进目录后用 `rg` + `--glob '!sessions/**' --glob '!npm/**'` 才跑通。该拦截机制已有独立条目，此处只作为操作路径记录。
