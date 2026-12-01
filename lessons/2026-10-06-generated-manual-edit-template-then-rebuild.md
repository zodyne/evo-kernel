---
id: generated-manual-edit-template-then-rebuild
type: lesson
status: candidate
scope: global
domain: doc-artifact-workflow
tags: [generated-artifact, template, build-script, html, manual, source-of-truth]
triggers:
  - "要改一份由脚本生成的 HTML/文档（手册、原理说明书、报表），不确定该动产物还是源"
  - "直接编辑生成物后重跑生成器，改动被覆盖（失败信号）"
  - "仓库里同时有 docs/xxx.html 与 python/tools/build_xxx.py + 模板，需要判断权威源"
  - "git diff 里只有生成物变化、模板/生成器没变（失败信号：下次重建就丢）"
  - "课件/说明书要加章节或互动，需要一处改、产物与数据一致"
created: 2026-10-06
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:6b104b36-8783-4b7e-92b1-13730010d689
last_verified: 2026-10-06
superseded_by: null
schema_version: 1
related: [report-generator-extend-via-optional-data-field]
---

# 改生成的说明书：动模板 + 生成器再重建，别 patch 产物

## 主张

`docs/adaptive_principle.html` 是 `python/tools/build_adaptive_manual.py` 由 `adaptive_manual_template.html`（加结果数据）生成的。会话要扩写第 5 节与互动实验台时，所有编辑都落在模板/生成器上，随后跑生成器重建产物——而不是直接改 `docs/*.html`。权威源是模板 + 生成器 + 数据，产物只是输出。

## 为什么

直接改产物有两个必然代价：下次重建覆盖（改动静默丢失），以及产物里手改的段落与模板不一致（后续 diff 无法归因是数据变了还是手改了）。本会话的提交把产物与模板一起带走（同一 commit 里 `docs/adaptive_principle.html` 与 `python/tools/adaptive_manual_template.html` 同时出现在 `git status`），说明改的是源；末条 assistant 也明确"这份 HTML 是生成的，所以改的是模板和生成器"。重建是可复核的：同一条 `build_adaptive_manual.py` 命令会打印产物字节数。

## 证据（切片命令 ↔ 结果）

- 编辑落在模板：多段 `python3 -B - <<'EOF' … T='adaptive_manual_template.html'; s=open(T, encoding='utf-8').read() …`（含 `T='adaptive_manual_template.html'` 的脚本化替换，见命令列表与写文件段）。
- 重建：`python3 -B python/tools/build_adaptive_manual.py 2>&1 | tail -1` → `已写 docs/adaptive_principle.html（575,372 字节）`。
- 产物与源同批进 git：`git status --short` → ` M docs/adaptive_principle.html  M docs/compute_opt/README.md  M python/tools/adaptive_manual_template.html  M python/tools/…`；随后提交 `12b9451 原理说明书：第 5 节补网络设计依据（tanh、16×16、输入、输出头）与互动实验台`。
- 生成器是数据驱动的：`build_adaptive_manual.py` 从 `RESULTS`/`data` 取数（`from common import RESULTS, data, …`），所以只改模板不改数据，章节里的数字仍来自旧数据。
- 末条 assistant："这份 HTML 是生成的，所以改的是 `python/tools/adaptive_manual_template.html` 和生成器 `build_ada…`"。

## 边界 / 反例

- 若生成器没有稳定复现能力（随机、时间戳、环境依赖），重建会带进无关 diff，需先固定种子/去掉时间戳。
- 模板里的脚本化替换要有唯一性断言（本会话 `rep()` 里 `assert s.count(a)==1` 曾触发过一次 AssertionError 中断——漂移是真实存在的），失败要当信号处理而不是绕过。
- 重建只保证"生成成功"，不保证产物可用；产物仍要过浏览器验证（见 headless 那条）。

## 失败信号（未来命中即该想起本条）

- 直接 patch 生成物，重建后发现改动没了。
- git 里只有产物变化、模板/生成器/数据没变。
- 产物与模板里的同一段文字已经不一致（有人绕过生成器改过）。
