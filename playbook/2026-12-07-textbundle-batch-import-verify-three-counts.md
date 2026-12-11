---
id: textbundle-batch-import-verify-three-counts
type: lesson
status: validated
scope: global
domain: doc-packaging
tags: [textbundle, craft, 批量导入, manifest, 对账, pymupdf, 页数]
triggers:
  - "批量生成 TextBundle / EPUB 之类文档包后再导入目标 app，准备宣布『全部导入完成』"
  - "对账脚本只报一个总数（bundle 数 / 文档数），但期望值、落盘值、转换值三个数各差一两个（失败信号）"
  - "构建脚本打印 84 bundles 而 Craft 侧只显示 84 篇、期望却是 85 篇，分不清少的是哪一篇"
  - "想用 JSON manifest 记录每篇文档的源文件与页数，需要一条能定位到『缺哪一组』的校验"
  - "文档包里混了 PDF/图片附件，担心转换时被截断但计数看不出来"
created: 2026-12-07
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a243d5-c07e-7085-8876-7d690b28ca1e
last_verified: 2026-12-07
superseded_by: null
schema_version: 1
related: [manifest-generation-must-exclude-gitignored-cache, rebuild-pdf-verify-against-head-version, pdf-page-count-regex-raw-bytes]
---

# 批量文档包导入后要三路对账（期望 / 落盘 / 转换），并且必须打印缺失项名字

## 主张

批量把 Markdown/PDF 打成 TextBundle 再交给导入器时，不要用「构建脚本打印了 N 个 bundle」当完成证据。
本例同一次投递里三个数不一样：manifest 期望 **85**、落盘 **84**、转换成功 **83**；只报一个总数就永远看不出
少的是哪一篇。对账脚本必须同时输出

1. `expected`（manifest 里的条目数）、
2. `actual`（磁盘上真实 bundle 数）、
3. `converted`（导入器/转换步骤实际产出的数），

并且打印 **missing 的名字列表**，而不只是差值。

## 为什么

批量生成 + 批量导入是两个独立的失败面：生成侧会静默漏一组（本例漏的是
`08 · 实现与验证源码 · 03 C99/C++11 内核、主机对账与板测程序`），导入侧会静默跳过某一类（转换 83 < 落盘 84）。
两处各丢一条，总数看起来只差 1，很容易被当成「有一篇重复了」而去查重，真正的漏项反而一直没人看。
本例第一次跑对账是 `AssertionError`（只有 `line 5` 这一个线索，等于没有信息），改成打印
`expected/actual/missing` 之后才一次定位到具体组名，补齐后再跑才是
`PASS: 85 bundles, 355 matching sources, 270 complete pages, 3 media files`——注意这条 PASS 里
源文件数（355）和 PDF 页数（270）也是各自对账过的独立字段，不是从 bundle 数推出来的。

## 证据（切片命令 ↔ 结果）

- 裸断言版本：`python3 - <<'PY' ... hashlib,json,re ... p=Path('dist/craft_library_20261205_full') ...` →
  `✗ Traceback (most recent call last): File "<stdin>", line 5, in <module> AssertionError  Command exited with code 1`（无任何可用信息）。
- 带名单的版本：同目录比对 manifest → `expected bundle count 85 actual 84 expected list 85 converted 83 missing ['08 · 实现与验证源码 · 03 C99/C++11 内核、主机对账与板测程序'] ex...`。
- 收敛后的判据：`PASS: 85 bundles, 355 matching sources, 270 complete pages, 3 media files`。
- 规模变化也是同一套数在动：先 `72 TextBundles, 157 sources, 270 PDF pages`，后 `84 TextBundles, 355 sources, 270 PDF pages`；
  两次 PDF 页数都是 270，说明页数这一维是独立核对过的，不是跟着源文件数漂。

## 边界 / 反例

- 目标 app 的「显示文档数」是第四个口径：本会话结束时 Craft 侧显示 84 篇（而 PASS 是 85 bundles），
  末条 assistant 也承认「视频页还需要单独核对」。所以 PASS 只证明投递物齐，不证明目标端全部可见。
- 数字相等也不等于内容对：本例 `355 matching sources` 是逐个 hash 对过的，只有这种逐条对账才能说「同一份」；
  单看 355 == 355 不构成证据。
- 该对账脚本会读 PDF 页数（fitz），页数 270 这类字段依赖 PDF 解析库可用；换环境先用
  `pdfinfo`/`pdftotext` 交叉验一页再信它。
