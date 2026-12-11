---
id: multi-repo-audit-head-status-fingerprint
type: lesson
status: validated
scope: global
domain: verification
tags: [read-only, batch-audit, git-status, head-sha, fingerprint, idempotency]
triggers:
  - "写一个批量审计/扫描上百个仓库的脚本，交付前要证明它没动过任何一个仓库"
  - "审计脚本里要跑 git 命令（status/log/describe），担心在别人的仓库里留下副作用"
  - "收尾想写『只读、无副作用』，手上只有脚本自己的日志（失败信号：没有各仓 HEAD/status 前后对照）"
  - "要说明审计结果可复现：同一输入跑两次应给出同一批 findings"
created: 2026-12-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a25d58-1c5e-77da-8816-b6b4c987acbe
last_verified: 2026-12-10
superseded_by: null
schema_version: 1
related: [readonly-verify-tmp-variant-git-status-proof, asan-ubsan-out-of-tree-ctest-audit]
---

# 批量审计多仓：用「每仓 HEAD + git status 指纹」前后比对自证只读，而不是靠脚本自己声明

**主张**：审计脚本要跨上百个仓库跑 git 时，"工作区干净"不能当基线（多数仓本来就有未提交改动）。正确做法是开工前为每个仓记录 `HEAD` 与 `git status` 的指纹（如 sha/内容 hash），审计跑完后重算一遍逐仓比对，输出里给出 `matching … : <仓数>` 这样的结论；再顺带对比两轮 findings 汇总，就能同时证明"没动仓库"和"结果可复现"。

**为什么**：跨仓审计脚本最容易在没人注意的地方产生副作用（写文件、改配置、在 git 命令上失手），而这些副作用在报告里完全看不出来。单个仓可以靠 `git status --porcelain` 空输出证明，但 100 个仓里大多数本来就有 ` M`/`??` 条目——只有**前后指纹相等**才是有意义的判据。findings 数前后一致则顺带证明扫描本身幂等（不因缓存/计数状态漂移）。

**做法（本会话实测）**：

1. 审计前遍历全部项目，对每个仓取 `git rev-parse HEAD` + 工作区状态摘要，算成指纹存内存。
2. 跑完整轮审计（本会话覆盖 100 个项目、其中 12 个子仓，耗时约 38 秒）。
3. 再遍历一遍重算指纹，逐仓比对；输出 `matching HEAD + git status fingerprints before/after audit: <仓数>` 与前后两轮 findings 汇总。
4. 报告里写"只读"，附这条输出，而不是一句自我声明。

**边界 / 反例**：

- 指纹只覆盖 `HEAD` 与受 git 跟踪/未跟踪状态：**被 .gitignore 忽略**的写入（`build/`、`.reports/`、`__pycache__`）不会体现在 status 里，指纹看不见。要覆盖这类，得另查目标目录的 mtime/内容，或确认写入落在仓外。
- 只在"开工时记录了基线"的前提下成立；中途重启脚本会丢基线。
- status 指纹对超大仓/上千仓有成本，跑两遍是额外开销，但比交付一句不可复查的"只读"划算。
- 指纹相等只说明文件与 git 状态没变，不等于"被测系统没被影响"（进程、外部缓存不在范围内）。

**证据**（session 01a25d58 切片，命令 ↔ 结果）：

- 指纹核对脚本 ↳ `12 subrepos: matching HEAD + git status fingerprints before/after audit: 100 332 {'高': 40, '中': 190, '低': 102} {'高': 40,…`（前段是仓数/项目数，后段是前后两轮 findings 严重度汇总）
- 同轮审计运行的耗时与规模 ↳ `AUDIT /Users/zodyne/prism/.reports/data/dev_audit_20261210.json 38.1s rows 354 severity {'高': 40, '中': 212, '低': 102}`
- 切片末尾交付说明也落在同一口径：`未提交`，且被审仓前后一致。

**失败信号（未来命中即该想起本条）**：

- 报告写"仅只读扫描，未改动任何仓库"，却拿不出任何前后对照。
- 审计脚本某次运行后，某仓出现 `index.lock`、`??` 探针文件或配置被改写——才回头想证明是自己干的还是本来就有。
- 同一份输入两次跑出不同的 findings 数，却把它当成"数据在变"。
