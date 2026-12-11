---
id: rg-a-when-text-file-has-nul
type: lesson
status: validated
scope: global
domain: shell-search
tags: [ripgrep, rg, binary, nul-byte, pdftotext, false-negative]
triggers:
  - "对 pdftotext / 文本抽取产出的 .txt 用 rg 搜关键词，只回一行 binary file matches（失败信号：看起来像语料里没这个词）"
  - "rg 的命中里既没有行号也没有内容，输出带 (found \"\\0\" byte around offset N)"
  - "准备据此下『语料里没有这个说法 / 这条引用是假的』之前"
  - "同一条命令加上 -a 后立刻打出带行号的命中"
created: 2026-09-30
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:c8e572fd-09e9-47a8-8253-ebadf4fab8db
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [packed-js-binary-forensics-use-rg-a, pdftotext-md5-roundtrip-verify-corpus-integrity]
---

# rg 只回一行 `binary file matches` 时，先加 `-a`，别当「没命中」

## 主张

`rg` 默认把**含 NUL 字节**的文件判为二进制：只打印一行 `binary file matches (found "\0" byte around offset N)`，不给行号也不给内容。它看起来像「没有命中」，实际是「命中被抑制了」。加 `-a`（`--text`）就会按文本处理、逐行输出命中。

## 为什么

「文本语料」不等于「没有 NUL 字节」：本会话的对象是 `pdftotext` 从 PDF 抽出来的 `.txt`，里面在 offset 8654 处混了一个 `\0`，文件被 rg 判为二进制。此时若直接下「原文里没有这个说法」的结论，就会把抽取产物的问题误判成引用/事实问题（同时 `-n` 也救不了：它同样什么都不打）。

## 证据（命令 ↔ 结果）

- 不加 `-a`：`rg -n "γ0|γ_0|γ 0|零偏" <pdftotext 产出的 .txt>` → `binary file matches (found "\0" byte around offset 8654)`
- 加 `-a`：`rg -a -n "零偏|4\.5 ?°|0\.0686|−3\.93" <同一个 .txt>` → `503:闭合零偏 γ0 ... rad ...`（拿到行号与内容，可继续核数值）

## 边界

- 先看失败信号里有没有 `found "\0" byte`：有 NUL 才用 `-a`；真的二进制文件用 `-a` 会打出无语义的长行（那种取证该用 `rg -a -o` 定长窗口，见 related）。
- `-a` 只把文件当文本读，不改变「文件本身脏/被截断」这一事实；对抽取语料做结论前，完整性仍要靠重抽取 + md5 之类的独立检查（见 related）。
