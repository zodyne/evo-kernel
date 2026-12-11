---
id: compile-db-directory-points-to-stale-checkout
type: fact
status: validated
scope: project:code-atlas
domain: build-system
tags: [compile_commands, compile-db, path-migration, ast, maw0101]
triggers:
  - "要从 maw0101_1.36/build-a53/compile_commands.json 取编译命令跑预处理/AST 审计"
  - "compile_commands.json 的 directory 出现 /Users/zodyne/Desktop/...，但源码 checkout 在 /Users/zodyne/Dev/...（失败信号：相对 -I 解析到不存在的树）"
  - "跨机器/搬家后 build 目录被整份拷过来，没有重新 configure，想直接复用旧编译数据库"
  - "AST 审计报 thirdpart/lwip/src/core/tcp.c:100:10: fatal error，但该源文件明明存在"
  - "要用 code-atlas 的 load_variant_compile_database 载入 variant 的编译命令"
created: 2026-12-02
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23554-e066-70a5-aa8a-8e4e2c343faf
last_verified: 2026-12-02
superseded_by: null
schema_version: 1
related: [compile-commands-per-tu-flag-audit, clangd-subproject-missing-compile-commands-failed-to-find]
---

# maw0101_1.36 的 compile_commands.json 指向 Desktop 旧树，消费前要按当前 repo root 重载

## 主张

`/Users/zodyne/Dev/maw0101_1.36/build-a53/compile_commands.json` 里的 `directory`/`file` 记录的是**另一棵树**：`/Users/zodyne/Desktop/maw0101_1.36/...`，而当前源码 checkout 在 `/Users/zodyne/Dev/maw0101_1.36`。直接按这份 JSON 的 `directory` 去解析相对 `-I`，会把头文件搜索落到旧树；正确做法是用 code-atlas 的 `load_variant_compile_database(repo, variant)` 载入——它输出的 `dir`/`file` 已经是当前 repo root（`/Users/zodyne/Dev/...`）。

## 证据（切片命令 ↔ 结果）

- 读当前检出下的编译库：
  `python3 -c '...Path("/Users/zodyne/Dev/maw0101_1.36/build-a53/compile_commands.json")...'`
  → 输出中出现 `/Users/zodyne/Desktop/maw0101_1.36/build-a53/thirdpart/lwip`、`/Users/zodyne/Desktop/maw0101_1.36/buil...`（旧树绝对路径）。
- 同会话 AST 审计里出现：
  `/Users/zodyne/Dev/maw0101_1.36/thirdpart/lwip/src/core/tcp.c:100:10: fatal error:`（报错文本在切片里被截断）。
- 走项目 loader：
  `PYTHONPATH=/Users/zodyne/Dev/code-atlas/src python3 -c 'from code_atlas.config import load_config; from code_atlas.indexer.compile_db import load_variant_compile_database; ...'`
  → `dir /Users/zodyne/Dev/maw0101_1.36/build-a53/thirdpart/lwip  file /Users/zodyne/Dev/maw0101_1.36/thirdpart/lwip/src/core/...`（已重算为 Dev 树）。
- loader 签名（同会话 `inspect` 得到）：`load_variant_compile_database(repo: RepoConfig, variant: VariantConfig, *, platform: str | None = None, sdk_probe: SDKProbe = ...)`，即需要传入 repo/variant 配置，不能只给路径。

## 为什么

编译数据库的 `directory` 是**绝对路径**，`-I`、`-include` 等相对参数都以它为基准解析。整份 build 目录从 Desktop 拷到 Dev（或从别的机器拷来）后，JSON 不会自动更新；此时命令看起来完全正常，但预处理会在错误的工作目录下找头文件。项目 loader 用当前配置的 repo root 重算 dir/file，才让同一批命令落到当前检出。

## 边界 / 反例

- 切片只断言了「JSON 里是 Desktop 路径、loader 输出是 Dev 路径」这一事实；`tcp.c:100:10: fatal error` 的完整文本被截断，本条**不**把它归因为唯一根因（还可能是缺宏/缺 include）。
- 如果 build 目录是本地新 configure 出来的，`directory` 本来就正确，不需要重载。
- 用 loader 时 `platform` 是 keyword-only 参数；不确定目标平台时不要凭默认值猜，先看 variant 配置。

## 失败信号（未来命中即该想起本条）

- 审计脚本输出里成片出现 `/Users/zodyne/Desktop/...`，但你以为在被审计的仓库是 `/Users/zodyne/Dev/...`。
- 预处理/`-fsyntax-only` 报某个存在文件的 `fatal error`，且失败集中在需要相对 `-I` 的子目录（thirdpart/lwip 等）。
- 同一份源码在两台机器上跑 AST 审计，通过率差异巨大而源码未变。
