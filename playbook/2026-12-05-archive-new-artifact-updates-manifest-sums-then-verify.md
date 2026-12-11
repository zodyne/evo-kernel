---
id: archive-new-artifact-updates-manifest-sums-then-verify
type: playbook
status: validated
scope: global
domain: archiving
tags: [archive, sha256sums, manifest, checksum, verification, weekly-report]
triggers:
  - "往带 SHA256SUMS / manifest.tsv / INDEX.md 的归档目录新增一份产物"
  - "只 cp 了新文件就想说归档更新完（失败信号：索引/清单/校验和与目录内容脱节）"
  - "准备往既有 SHA256SUMS 追加一行，不确定路径前缀和行尾格式"
  - "归档收尾要给出『哈希全对得上』的可复核结论"
  - "shasum -c 报 No such file 或漏行，怀疑追加行的格式/换行不对"
created: 2026-12-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23e7b-17fe-71ba-872d-f25a8d9e87e3
last_verified: 2026-12-05
superseded_by: null
schema_version: 1
related: [sha256-file-crlf-breaks-shasum-check, textbundle-batch-import-verify-three-counts]
---

# 归档新增产物：先看行格式，再同步 index/manifest/sums，最后全量 `shasum -c`

## 主张

往带 `SHA256SUMS` + `manifest.tsv` + `INDEX.md` 的归档目录（`~/Dev/weekly-reports`）新增一期产物时：
先 `head -8 SHA256SUMS` / `grep -n '<项目名>' SHA256SUMS` 看现有行的路径前缀与排序，
再 `tail -c 200 manifest.tsv | od` 确认清单结尾有换行；然后 `cp` 产物、算 `shasum -a 256`、
把同一 hash 同步进 index/manifest/sums 三处，收尾用 `shasum -a 256 -c SHA256SUMS` 全量校验。
本次结果 `shasum rc=0`、23 行全 OK、无失败行，这才算「归档更新完」。

## 为什么

索引、清单、校验和是三份独立文件，只 `cp` 产物会让三者与目录内容脱节，后来人按 manifest 找不到这期、
或按 sums 校验时因缺行/多行报错。先读格式再追加，是因为 `-c` 依赖精确的「hash + 两空格 + 路径」与路径前缀（本例 `./`）；
换行缺失则新行会与上一行粘连成一条坏行。全量 `-c` 比只打印新 hash 多证一件事：旧文件没被顺手改坏。

## 证据（切片命令 ↔ 结果）

- 先读格式与尾部：`head -8 SHA256SUMS; grep -n "CCM" SHA256SUMS; tail -c 200 manifest.tsv | od` →
  现有行形如 `067178ebdf0cd74f51ca7df95e8e04bd32ad42fa0a1f6f28b00e5dc3b9801c96  ./AFM761/2026-W46-afm761-report.md`。
- 落盘 + 同步三处：`cp ... "CCM调制算法研究/CCM调制算法研究_W50_周报.xlsx" && H=$(shasum -a 256 ...)` →
  `sha=026fcc4176d7c4fd2af7cf8eacb8f2186b92484f010e1b6177c1ba422891f2d6  index/manifest/sums updated`。
- 全量校验：`shasum -a 256 -c SHA256SUMS > /tmp/sums.out 2>&1` → `shasum rc=0`、`23` 行 OK、`grep -v "OK$"` 无输出。

## 边界 / 反例

- 只在本机同一目录验证过；路径是相对 `./` 前缀，从别处（或换机器）执行 `-c` 前必须先 `cd` 到归档根。
- `-c` 通过只证明文件内容与清单一致，不证明 manifest 里的期号/标题/日期等元数据写对。
- 追加行若插在中间，`SHA256SUMS` 的排序惯例会被破坏（`-c` 仍能通过），要不要保持排序取决于该目录的约定，本次未验证。
