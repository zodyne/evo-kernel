---
id: gate-report-strict-target-standin-repo
type: lesson
status: validated
scope: project:code-atlas
domain: acceptance-gates
tags: [gate-report, strict-target, standin-repo, acceptance, blocked]
triggers:
  - "读 gate-report.json 看到某个 gate BLOCKED / PASS，要判它是真实目标还是替身仓库跑出来的"
  - "报告里 strict_target: false 或 measured_repo 指向 .target-validation/repo（失败信号：测的是替身）"
  - "验收结论要引用某轮门禁数字，先确认 measured_repo 是哪个仓库"
  - "同一套门禁脚本跑出 BLOCKED 与 PASS 两轮，不知道该信哪一轮"
created: 2026-12-01
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a2309f-303d-7299-8ca5-45775531ab19
last_verified: 2026-12-01
superseded_by: null
schema_version: 1
related: [doc-metric-command-artifact-target-mismatch, charter-lock-regenerate-after-charter-edit]
---

# 门禁报告先看 `measured_repo` + `strict_target`：替身仓库那轮只能是 BLOCKED

**主张**：判读 `.atlas-gates/*/gate-report.json` 时先看两个字段，再看 gate 结论：
`measured_repo` 指向 `.target-validation/repo` 且 `strict_target: false` 的那一轮**测的是替身仓库**，
G1-1 只能记 BLOCKED，既不能当「实现没做到」也不能当「已通过」；
`measured_repo` 为真实目标（本会话 `/Users/zodyne/Dev/maw0101_1.36`）且 `strict_target: true` 的那一轮才是正式结果。

## 为什么

门禁脚本对「真实目标」与「开发副本/替身仓库」走同一份报告格式，唯一区分就是这两个字段。
如果只读 `overall_status` 或 gate 名，替身那轮的 BLOCKED 会被误读成功能缺陷（于是去改实现），
真实目标那轮的 PASS 也可能被误当成「换到替身也能过」（于是敢在副本上放行）。
判读成本是一次 JSON 读取，误读成本是整轮返工——本会话里两轮报告的差异仅此两字段，结论却是 BLOCKED ↔ PASS。

## 边界

- `strict_target: true` 只说明测量对象正确，不说明所有 gate 都过：同轮仍可出现 `overall UNCERTAIN` 与个别 gate 的 UNCERTAIN。
- 换了判据版本（如 v3 判据修订）后，旧轮的 `measured_repo` 正确也不代表数字可继续引用。
- 该项目专用字段，跨项目迁移时对应的是「报告里记录测量对象/严格模式」的同类字段，不是字段名字面。

## 证据（本会话切片，命令 ↔ 结果逐字）

替身仓库那轮：

```
$ python3 -c "import json; d=json.load(open('.atlas-gates/M1/20261201-010542-308245/gate-report.json')); for k,v in d[..."
  ↳ G1-1 BLOCKED {"measured_repo": "/Users/zodyne/Dev/code-atlas/.target-validation/repo", "strict_target": false, "suppleme...
```

真实目标那轮（precheck）：

```
$ python3 -c "import json; d=json.load(open('.atlas-gates/M1-precheck/20261201-072048-723704/gate-report.json')); g=d[..."
  ↳ == G1-1 PASS {  "measured_repo": "/Users/zodyne/Dev/maw0101_1.36",  "strict_target": true,  "supplementary_status": "PAS
```

后续复跑同样记录测量对象与工作树状态，可用于区分「换代码」与「换被测对象」：

```
$ python3 - <<'PY'  import json  p='.atlas-gates/M1-precheck/20261201-090645-524795/gate-report.json' ...
  ↳ overall UNCERTAIN commit 11289c67c0d01549c65f879a4c409a66021fe181 dirty [] G1-1 PASS G1-2 PASS G1-3 UNCERTAIN
```
