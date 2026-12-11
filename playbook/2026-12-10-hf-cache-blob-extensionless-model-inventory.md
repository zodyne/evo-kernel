---
id: hf-cache-blob-extensionless-model-inventory
type: lesson
status: validated
scope: global
domain: disk-cleanup
tags: [huggingface, hf-cache, blobs, model-files, find, du]
triggers:
  - "盘点本机装了哪些本地模型 / 清理 huggingface 缓存，先看占了多少磁盘"
  - "按 *.gguf / *.safetensors / *.onnx 找模型文件，结果只报出一两个（失败信号：HF 缓存的 blobs 无扩展名，没被扫到）"
  - "~/.cache/huggingface/hub/blobs 下全是 sha 名字，不知道哪个 blob 属于哪个模型"
  - "删完 models--* 目录要确认空间真的回收、hub 里还剩什么"
created: 2026-12-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23549-379a-7195-9fd2-47ce3ba713ad
last_verified: 2026-12-10
superseded_by: null
schema_version: 1
related: [residue-cleanup-runtime-vs-data-vs-references, local-llm-agent-usage-inventory]
---

# 按扩展名 find 会漏掉 HuggingFace 缓存：blobs 是 sha 命名、无扩展名，要按 models--* 目录 du + 读 .refs 认领

**主张**：盘点本机模型文件时，`find -name "*.gguf" -o -name "*.safetensors" -o -name "*.onnx"` 这类扩展名过滤会漏掉 HuggingFace hub 缓存——`~/.cache/huggingface/hub/blobs/**` 里的文件以 sha256 命名、没有扩展名。本会话 `find ~ -maxdepth 5` 只报出 `~/models/Qwen2.5-Coder-14B-Instruct-Q4_K_M.gguf` 和 `~/.cache/hyperframes/tts/models/kokoro-v1.0.onnx`，而 `du -sh ~/.cache/huggingface` 是 **763M**。正确盘点是 `du -sh ~/.cache/huggingface/hub/models--*`；要判某个 blob 属于哪个模型，读同目录的 `<sha>.refs` 文件（内容为 `models--<org>--<name>`）。

**为什么**：HF 缓存是内容寻址存储，blob 名只是 sha256 前缀，路径还有 `blobs/<2 字符>/` 一层，扩展名过滤和浅层 find 都命中不了。没有 repo 名（`models--Systran--faster-whisper-small`、`models--StemSplitio--htdemucs-onnx` 这类）就无法判断哪些能删、哪些是别的工具仍在用的。

**边界 / 反例**：

- `.refs` 只说明该 blob 曾被哪个 repo 引用，不等于"现在还有人用"；删前仍要查消费方（见 related）。
- 删掉 `models--*` 后 hub 目录可能留下空骨架/refs，本会话实测 `763M → 16K`，残留是目录而非数据，别把 `du` 的 16K 当成没删干净。
- 本条只覆盖 HF hub 缓存；`~/.cache/torch`（本会话 80M）、`~/.cache/hyperframes/tts`（337M）是另外的缓存树，按同样思路单独 du。

**证据**（session 01a23549 切片，命令 ↔ 结果）：

- `du -sh ~/.cache/huggingface/* 2>/dev/null | sort -rh` ↳ `763M /Users/zodyne/.cache/huggingface/hub 460K /Users/zodyne/.cache/huggingface/xet`
- `cd ~ && find . -maxdepth 5 \( -name "*.gguf" -o -name "*.safetensors" -o -name "*.onnx" … \) -not -path "./Downloads/*"` ↳ `./models/Qwen2.5-Coder-14B-Instruct-Q4_K_M.gguf`、`./.cache/hyperframes/tts/models/kokoro-v1.0.onnx`（无 HF 缓存条目）
- `cd ~/.cache/huggingface/hub && for f in blobs/e6/*.refs blobs/fb/*.refs; do … cat "$f" …` ↳ `--- blobs/e6/e69fec6e40a2e2d94f4aa4d57d93cd238f81300502d7d86a9180621d75c2567b.refs models--Systran--faster-whisper-small`
- `rm -rf models--Systran--faster-whisper-* …` 前后 `du -sh ~/.cache/huggingface` ↳ `=== before === 763M` / `=== after ===  16K`
