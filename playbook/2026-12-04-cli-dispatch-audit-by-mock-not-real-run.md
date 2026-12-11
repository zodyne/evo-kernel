---
id: cli-dispatch-audit-by-mock-not-real-run
type: playbook
status: validated
scope: global
domain: verification
tags: [read-only-audit, unittest-mock, dispatch, exit-code, no-save, python]
triggers:
  - "只读审计一个 `<领域> <脚本>` 式脚本集线器的子命令分派，不想真跑重管线"
  - "要证明分派器的每条分支都能命中、退出码正确、且不落盘（失败信号：只能靠读代码断言）"
  - "审计别人的工作树，要求跑完不留证据之外的文件"
  - "脚本集线器的 usage 文本与真实分派是否一致，无从机械核对"
  - "想用一条命令打印『N 条分派全部命中』当审计证据"
created: 2026-12-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23f93-80c0-757e-98d6-c88f1ce15f7c
last_verified: 2026-12-04
superseded_by: null
schema_version: 1
related: [readonly-verify-tmp-variant-git-status-proof, cross-repo-import-no-bytecode-write]
---

# 审计脚本集线器的分派表：patch 掉真实执行体，在进程内逐条断言

## 主张

只读审计一个「`<领域> <脚本>`」式 Python 脚本集线器（本次是 `python/bench`）时，不必真跑管线：`PYTHONPATH=<包根> python3 -c` 里 `from unittest.mock import patch, Mock`，把每个分派的真实执行体替换成 `Mock`，然后逐条断言**分派命中 + 退出码 + 是否落盘 + 输出 JSON schema**，最后打印一行汇总结论。这样既不动被测工作树，也不会因为重管线跑很久/写产物而污染审计基线。

## 证据（切片命令 ↔ 结果）

- `$ PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=python python3 -c 'import contextlib, io, json, sys; from unittest.mock import patch, Mock; from bench.capture im…'`（切片截断了 `-c` 正文后半段）。
- ↳ `mock report: no-save, FAIL exit, rerun JSON schema and all three dispatches verified usage: python3.14 bench capture rep…`

这条输出同时给出了四类断言的结果：`no-save`（该分支不落盘）、`FAIL exit`（失败路径的退出码）、`rerun JSON schema`（重跑分支的输出结构）、`all three dispatches verified`（三条分派全部命中）；末尾的 `usage:` 文本说明分派器（含其 usage 提示）也在 patch 下走到了。

## 为什么

集线器的风险集中在分派层而不是计算层：分派写错（分支名拼错、默认分支吞掉未知子命令、失败路径仍 exit 0、本该 `--no-save` 的分支写了文件）都不会被真实跑一次覆盖到，真实跑只覆盖你恰好选中的那条分支，而且会写产物、耗时。把执行体换成 Mock 后，一次进程启动就能把所有分支都走一遍，且断言项可以整除成可复核的一行文本，适合放进审计报告。

## 边界 / 反例

- 只证明「分派/退出码/落盘语义」这一层契约，不证明被 patch 掉的执行体算得对；数值正确性要另外取证。
- 切片里 `-c` 正文被截断（`from bench.capture im…`），所以本条不能当作可直接复跑的脚本模板；断言的具体写法（`patch` 目标名、`contextlib`/`io` 的用途）需要按被测集线器重新确认。
- `PYTHONDONTWRITEBYTECODE=1` 是必需的配套纪律，否则审计本身就会在只读工作树里落 `__pycache__`（见 related）。
- 若分派器在 import 期就有副作用（读配置、建目录），`from ... import` 这一步已经越界，得先确认 import 本身无写入。

## 失败信号

- 审计分派层时只能写「读代码看，三条分支应该都对」——没有命令与输出。
- 为了验证某个子命令而真跑了整条处理链，审计过程自身产生新产物/新 mtime。
- 报告里只有 `--help` 打出的 usage，没有每条分支是否命中的记录。
