---
id: ar-extraction-drops-object-files-in-cwd
type: lesson
status: candidate
scope: global
domain: c-testing
tags: [ar, static-library, cwd, gitignore, probe-hygiene]
triggers:
  - "用 ar 从 build/**/lib*.a 解包 .o 成员做 nm/符号分析"
  - "探测完 git status 报 0 个 .o 变化（失败信号：解包残渣被 .gitignore 掩盖）"
  - "仓库根/当前目录出现 mtime 与本次构建同批的 *.o 文件"
  - "准备 rsync/打包/提交一个刚做过 ar 解包的仓库"
  - "只读审查被测仓库，要求不留任何磁盘残渣"
created: 2026-10-06
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3dd-8cb7-7475-af70-3683cc633ae5
last_verified: 2026-10-06
superseded_by: null
schema_version: 1
related: [git-diff-empty-for-untracked-file, built-static-lib-standalone-probe]
---

# ar 解包要显式换到临时 cwd，成员 .o 会掉进当前目录且常被 .gitignore 掩盖

## 主张

用 `ar` 从静态库解包成员（`ar x`）做符号分析时，解包目标由 **cwd** 决定，不会自动进临时目录；一旦探测脚本/命令继承了仓库根的 cwd，成员 `.o` 就撒在当前目录。这些 `.o` 又常命中仓库 ignore 规则，`git status` 显示 0 个未跟踪项，残渣在“仓库干净”的表象下留存，直到下次 rsync/打包/提交才被带出去。解包必须在临时目录里执行（脚本里 `tempfile.mkdtemp()`、或 `cd "$(mktemp -d)"` 后再解包），探测后用 `ls *.o`/`find` 复核。

## 为什么

`git status`/`git diff` 只看得见未被 ignore 的文件；被 ignore 的 `.o` 对它们完全隐身（参见 related 的 `git-diff-empty-for-untracked-file`）。所以「探测完 git 报干净」不能证明没弄脏工作区——只读审计尤其会因此把残渣留给下一个人。

## 证据（本会话切片，命令 ↔ 结果逐字）

- 探测之后仓库根满是被解出来的成员对象：`cd /Users/zodyne/Dev/algommw-plus && ls -la *.o 2>/dev/null | head -3; …; cat .gitig…` ↳ `-rw-r--r--@ 1 zodyne staff 8592 Sep 18 17:34 beam.c.o` / `… 11520 Sep 18 17:34 cfar.c.o`（mtime 与同批 clean build 相同）。
- 代理自己把成因写进命令回显并清理：`ls -la *.o | awk … | sort -u && echo "--- removing accidental ar extraction (untracked+ignored, created by my probe) ---" …` ↳ `Sep 18 17:34 --- removing accidental ar extraction (untracked+ignored, created by my probe) --- 0 ?? docs/specs/…`——`.o` 在 `git status` 里计数为 0，未被 ignore 的只有 `docs/specs/…`。
- 对照：同一会话里带显式绝对路径 + tempfile 的归档分析脚本运行干净：`a=os.path.abspath('build/core/libcore.a')` …（切片截断）↳ `archive members: 27  music.c.o ['___sincosf_stret', '_sinf']`，未再产生仓库根残渣。

## 边界 / 反例

- 只针对**解包到磁盘**的路径；`ar t`（只列成员名）、`ar p`（成员打到 stdout）不落盘，不触发本条。
- 若解包目录不在任何 ignore 规则下，`git status` 会显示 `??`，能被常规检查发现；本条的隐蔽性来自 ignore 规则（本会话切片把 `cat .gitignore` 正文截断了，代理对残渣的标记是 untracked+ignored）。
- 「显式换 cwd」不要求非去 /tmp：任何可追踪、非仓库根的目录都行，关键是不要让 `ar` 继承仓库 cwd。

## 失败信号（未来命中即该想起本条）

- 刚跑过 `ar x`/归档探测，`git status` 却 0 变化，同时目录里出现一批 mtime 与本次构建相同的 `.o`。
- 只读审计收尾时 `git status` 干净，但仓库根多出 `*.c.o`/`*.o` 成员文件。
- 打包/rsync 一份“干净”的仓库时把未跟踪的 `.o` 一起带走。
