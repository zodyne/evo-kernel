---
id: manifest-generation-must-exclude-gitignored-cache
type: lesson
status: candidate
scope: global
domain: verification
tags: [manifest, sha256, gitignore, check-ignore, baseline, cache]
triggers:
  - "从活工作树用 find 生成基线清单（baseline manifest），或核对清单的覆盖范围"
  - "清单条目数与磁盘 / git 受控文件数对不上（失败信号：104 条 vs 100 个文件）"
  - "清单里出现 .cache / .venv / build 之类本地产物路径"
  - "哈希校验全绿，想据此声称『清单完整覆盖了要迁移的源码』之前"
  - "要判断清单里某个路径是被 gitignore 的缓存还是受控源码"
created: 2026-10-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3dd-8d3d-7475-af70-368626dd1ff0
last_verified: 2026-10-08
superseded_by: null
schema_version: 1
related: [dirty-worktree-port-baseline-must-pin-uncommitted-state, git-check-ignore-before-committing-sensitive-notes]
---

# 基线清单要显式排除被 gitignore 的本地缓存，哈希全绿 != 清单范围正确

## 主张

从活工作树遍历生成/核对文件基线清单时，要先用 `git check-ignore -v` 把路径分成「受控源码」
与「被 gitignore 的本地产物」，并把 `.cache` 这类缓存显式剔出清单（生成时 `--exclude` 或过滤）。
否则清单会混进编辑器/语言服务器的缓存文件，条目数与磁盘/受控文件数对不上，而
**逐条 sha256 校验全绿也发现不了**——它只证明「清单里的每条与磁盘当前一致」，不证明
「清单范围就是要迁移/审计的那批文件」。

## 为什么

`find` / glob 按文件系统遍历，不看 `.gitignore`；活工作树里的 `.cache/neocmakelsp/` 一类目录
会被原样收进清单。校验脚本又通常按清单条目逐个查存在性与哈希，于是「104 条全部 ok」与
「磁盘 100 个文件」可以同时成立，范围问题被全绿结果掩盖。判定某个可疑路径的性质，用
`git check-ignore -v <path>`（exit 0 = 已忽略）+ `git ls-files --error-unmatch <path>`
（报 did not match = 不受控）最直接。

## 证据（切片命令 ↔ 结果，逐字；切片对长输出有截断）

- 清单里确有缓存路径：`$ grep -n 'cache' docs/baseline-manifest.txt | head -20` →
  `61:5702deb440acee8d4973a602ecc17e3c19b4f2b738b607344d5a797236f662ef  core/src/dpu/doa/.cache/neocmakelsp/project_complet…`（切片截断）
- 该路径被判为忽略且未跟踪：
  `=== .cache ignored? .gitignore:5:.cache/	core/src/dpu/doa/.cache/neocmakelsp/tree_map_cache.json === tracked? error: pat…`（切片截断）
  —— 前半是 `git check-ignore -v` 的 `.gitignore:5:.cache/`，后半是 `git ls-files --error-unmatch` 的 unmatched 报错。
- 清单校验结果：`entries: 104 ok: 104 mismatch: 0 missing: 0 disk files: 100 on disk not in manifest: 0`
  —— 清单条目数（104）与磁盘文件数（100）对不上，但逐条校验没有任何 mismatch/missing。

## 边界 / 反例

- 本条只主张「哈希全绿不等于清单范围正确，清单核对要处理 ignore 分类」，**不主张**本会话的
  baseline manifest 已经导致搬入错误——切片里没有该结论。
- 若项目有意把某些被 ignore 的产物纳入基线（如可复现数据、`build/` 里的对拍产物），应作为
  显式放行项按用途写入，而不是靠「find 能扫到」顺带纳入。
- 被 ignore ≠ 一定不该进清单：只用来决定「这是不是受控源码集」这一口径；把它当迁移基线时，
  被忽略文件不参与「逐字搬入源码」的覆盖度统计。

## 失败信号（未来命中即该想起本条）

- 清单条目数与 `git ls-files` 数、或源码树实际文件数对不上，但哈希校验 0 mismatch。
- manifest 里出现 `.cache/`、`.venv/`、`build/`、编辑器临时文件路径。
- 核对人只跑了一遍哈希校验，就宣布「基线清单完整、可复现」。
