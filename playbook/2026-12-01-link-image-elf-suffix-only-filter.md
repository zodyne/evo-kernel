---
id: link-image-elf-suffix-only-filter
type: lesson
status: validated
scope: project:code-atlas
domain: static-analysis
tags: [code-atlas, parse-link-images, elf-suffix, toolchain-portability, test-fixture]
triggers:
  - "把 code-atlas 索引指向非 ELF 工具链产物（.axf/.out/.bin/无后缀），映像归属或跨映像符号查询为空（失败信号）"
  - "给 parse_link_images 增加别的链接产物后缀，或解释为什么某个映像没进 images 列表"
  - "复核『映像层/runner 测试通过』这句话：test_index_runner_v22.py 里 images 是一个空列表"
  - "回答『这个工具换 ARM/厂商工具链还要改哪里』，正在盘点产物形态假设"
created: 2026-12-01
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a230f1-fdb0-738b-8e01-09574b79da07
last_verified: 2026-12-01
superseded_by: null
schema_version: 1
related: [compile-db-directory-points-to-stale-checkout]
---

# 链接映像的后缀判据只有 `.elf`，而 runner 测试喂的是空 images 列表

## 主张

`parse_link_images` 里对链接映像的唯一后缀判据是 `.elf`（`compile_db.py:632`，与 `image_output is None` 并列在同一个条件里）；同时 runner 侧测试把 `images` 写成 `[]`。所以在索引非 ELF 工具链（`.axf` / `.out` / 无后缀产物）时，映像归属会是空的而测试仍全绿。排查「映像表为空 / 符号查不到所属映像」时，第一站是这行后缀判据，第二站是测试夹具到底有没有喂过非空映像列表。

## 证据（切片命令 ↔ 结果）

- 映像解析入口：`sed -n '589,670p' src/code_atlas/indexer/compile_db.py`
  → `def parse_link_images(build_dir: str | os.PathLike[str], commands: Iterable[CompileCommand],) -> LinkImages:`
- 全文件唯一的 `.elf` 判据：`rg -n '\.elf' src/code_atlas/indexer/compile_db.py`
  → `632:        if image_output is None or image_output.suffix != ".elf":`
  （同一条件里「没有输出」与「后缀不是 .elf」走同一分支，没有第二个后缀白名单或配置项。）
- 消费面存在：`rg -n 'link\.txt|CMakeFiles|File API|cmake|images|unmatched' src/code_atlas/indexer/*.py`
  → `src/code_atlas/indexer/compile_db.py:116: images: tuple[LinkImage, ...]`
- 测试面：`rg -n 'parse_link_images|\.elf|images' tests/test_compile_db_v22.py tests/test_index_runner_v22.py`
  → `tests/test_index_runner_v22.py:122: images = []`、`tests/test_compile_db_v22.py:12: parse_link_images,`
  （runner 的夹具里映像列表是空的，`.elf` 后缀那条判据在集成层没有被真实产物触发过。）

## 为什么

后缀白名单是一种静默的形态假设：判据不满足时不会报「不支持的工具链」，只会少一行映像，最终表现为映像归属/跨映像符号为空的查询结果。加上集成测试喂空列表，这个假设在 CI 里永远不会被证伪——排查时会先怀疑符号解析或编译数据库，而真正的原因是一个字符串比较。所以把它当成「换工具链清单」的一条固定检查项，而不是等出问题再逆推。

## 边界 / 反例

- 目标仓库（maw0101，`build-a53`）本来就产出 `.elf`，这条判据在当前目标上不构成缺陷；本条只针对「换非 ELF 工具链/交付通用化」的场景。
- 若后续把后缀做成配置项或加多后缀白名单，本条前提失效，应按新代码复核。
- 切片只拿到第 632 行的条件本身，没有读到分支体；「走同一分支」是条件结构的直接读法，若分支体另有兜底（如改用 `elf` 头魔数嗅探）需以源码复核为准。
- 空 `images` 列表的测试也可能是在覆盖「无映像」分支的合法用例；本条反对的是把它当成映像解析的完整覆盖证据。

## 失败信号（未来命中即该想起本条）

- 换了工具链后 images 为空、跨映像符号查询空空如也，但没有任何报错或 warning。
- 结论里写「映像层测试通过」，唯一依据是 runner 测试（夹具 `images = []`）。
- 准备用「加一条工具链 profile」解决映像缺失，而没有先看后缀判据。
