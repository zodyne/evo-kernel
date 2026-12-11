---
id: doc-relocation-link-anchor-gate
type: lesson
status: validated
scope: global
domain: documentation
tags: [markdown, relative-links, anchors, docs-archive, relocation, verification]
triggers:
  - "把 docs/ 下的文档 mv 进 docs/archive/ 或重组文档目录"
  - "归档/搬迁 markdown 之后要证明没有留下断链（失败信号：链接目标 test -e 不存在）"
  - "文档里相对链接带 #锚点，标题改名/合并后怀疑失效"
  - "收尾报告要写『全库链接均已解析』，需要一条可复跑的校验记录"
  - "只 grep 了旧文件名就认为没有残留引用（失败信号：链接 resolved 数下降）"
created: 2026-12-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23f54-cb92-757e-98d6-c8885355c007
last_verified: 2026-12-04
superseded_by: null
schema_version: 1
related: [docs-code-path-refs-existence-scan, retire-doc-scan-residual-refs, 2026-07-27-git-mv-bulk-verify-byte-identical-renames, markdown-doc-anchor-count-drift]
---

# 文档归档/搬迁后，闸门是「全库相对链接 + #锚点逐条解析」，不是 grep 旧文件名

## 主张

把 markdown 搬进 `docs/archive/`（或任何目录重组）之后，收尾要跑一个**解析器**：遍历受控的 `*.md`，把每个相对链接拆成「路径 + `#fragment`」，路径按当前文件位置解析并 `test -e`，锚点按目标文件的标题 slug 核对。本次三轮分别报 `248` / `249` / `255` 个 link/anchor target（前两轮各 `14` 个 heading anchor），全部 resolved；同一次审计脚本还顺带抓到正文里一个**不存在的路径 token**（`python/viz/ui/widgets/param*`）。判据是「全部 resolved」，不是「数量不变」——补链会让目标数从 248 长到 255。

## 为什么

`mv` 改变的是相对链接的解析基准：同一行 `[...](../x.md)` 在 `docs/` 下与在 `docs/archive/` 下指向不同位置；标题被改名/合并时 `#anchor` 也会静默失效。`rg '<旧文件名>'` 只能证明「没有字符串残留」，证明不了 `../x.md#foo` 解析得到；反过来，链接检查也抓不到「指向了另一个仍然存在的文件」这种语义漂移，所以两者是互补的，不能互相替代。

## 证据（切片命令 ↔ 结果）

- 搬迁动作带前置断言：`test -f docs/ui-alignment-audit.md; test ! -e docs/archive/ui-alignment-audit.md; mv docs/ui-alignment-audit.md docs/archive/ui-alignment-audit.md` → 无输出（成功）。
- 审计脚本（heredoc，`from urllib.parse import unquote, urlsplit` + `Path` 遍历）→ 首轮汇总 `Markdown relative links: 249 targets, including 14 Markdown anchors, all resolved`。
- 同一轮里对正文路径 token 的抽查报错：`rg: python/viz/ui/widgets/param*: No such file or directory (os error 2)`——说明文档正文引用了一个不存在的目录 glob，纯链接检查发现不了这类 token。
- 第二轮：`Resolved 248 Markdown internal links (14 checked heading anchors). README/profile catalog and Compass/check.py agree …`
- 收尾轮：`255 Markdown links/anchors verified; changed Python parsed Both archived evidence files match their original bytes`（同轮还跑了 `git diff --check`）。

## 边界 / 反例

- 校验脚本只存在于会话 heredoc，未入仓；切片把脚本正文与多数命中行截断，**不能照抄重跑**，只能按汇总行引用。
- 锚点只覆盖了 14 个 markdown heading 锚，未覆盖 HTML `id=`、大小写差异、以及渲染器特有的 slug 规则；跨仓库/外链也不在此闸门内。
- 「all resolved」只证明链接可达，不证明链接语义仍正确（可能指向另一个仍然存在的文件），也替代不了 `git mv` 的字节一致性检查（见 related 条目）。
