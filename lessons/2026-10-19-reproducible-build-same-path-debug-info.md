---
id: reproducible-build-same-path-debug-info
type: lesson
status: candidate
scope: global
domain: build-verification
tags: [reproducible-build, debug-info, path, ci, hash, gate]
triggers:
  - "CI 里做“同提交重建必须逐字节相同”的门禁"
  - "重建的 .so/.a 哈希对不上，但源码、工具链、参数都没变（失败信号：构建路径不同）"
  - "库里带 -g 调试信息，想判断哈希漂移是代码变了还是路径变了"
  - "换 runner 工作目录后重建门禁失败"
  - "要把“干净重建”写成可执行的验收条件"
created: 2026-10-19
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:3354e129-397a-4ebc-a9fb-2fcb6f477090
last_verified: 2026-10-19
superseded_by: null
schema_version: 1
related: [build-migration-accept-byte-identical-artifact, delivery-package-prune-verify-by-clean-rebuild]
---

# 带调试信息的二进制做逐字节重建门禁，必须在同一构建路径下重建

## 主张

同一提交、同一工具链、同一组编译参数，并不足以保证重建产物逐字节相同：如果库带调试信息（`-g`），调试信息会记录构建路径，换一个工作目录重建就会让哈希漂移。因此“逐字节重建”门禁（本会话的 G10）必须把“在同一路径下干净构建”写成硬条件，否则失败会被误判成代码/工具链问题。

## 为什么

调试信息里包含编译单元路径、`DW_AT_comp_dir` 等与源码内容无关的字符串；链接器还会写入构建路径相关的元数据。路径一变，`.debug_*` 段就变，整库哈希必然不同，但 `.text` 代码段可能完全没变。把路径固定住，逐字节哈希才只在“代码真的变了”时失败。

## 证据（会话切片命令 ↔ 结果）

- `ci/rebuild_and_compare.sh` 的注释明确写了门禁条件：
  `G10：同一提交在同一路径下干净构建一次，库必须与流水线前面构建的逐字节相同。库里带调试信息，...`
- 该门禁在发布流水线里实际执行并通过：
  `release 作业: success，耗时 26 秒 | G10 通过：重建的库逐字节相同，sha256 a9fa5d18409c6093…`。

## 边界 / 反例

- “同一路径”只解决路径噪声；工具链版本、编译参数、环境变量、源码提交也必须一致，缺一项哈希都可能变。
- 如果构建时 strip 掉调试信息，或使用 `-fdebug-prefix-map` / `-ffile-prefix-map` 做路径归一化，才可能做到跨路径/跨机器可复现；那时门禁条件要相应改写。
- 跨机器重建（不同 runner 工作目录）不要直接比整库哈希；先用路径映射，或退到 `.text`/段哈希对账。
- 这条不适用于“允许合法数值差异”的场景；那种场景应使用容差而不是逐字节。
