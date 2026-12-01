---
id: charter-lock-regenerate-after-charter-edit
type: lesson
status: candidate
scope: global
domain: verification
tags: [evidence-ledger, charter-lock, governance, validate-status, sha256]
triggers:
  - "按 evidence-ledger 模板改了 governance/PROJECT_CHARTER.md（改档位/改门禁数字）后跑 scripts/validate_status.py"
  - "validate_status.py 报 PROJECT_CHARTER.md 与 charter.lock 不一致、疑似未经批准的修改（失败信号）"
  - "删掉 governance/charter.lock 是否安全 / 谁来重新生成它（失败信号：以为锁文件是手写的）"
  - "要在 DECISIONS.md 里补一条『本期改章程』的决议并让校验重新通过"
  - "接手一个 governance/ 下带 charter.lock 的仓库，想知道哪些改动会被哈希锁拦住"
created: 2026-10-22
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:b971f5eb-d9db-4f5c-9151-a400f604f491
last_verified: 2026-10-22
superseded_by: null
schema_version: 1
---

# 改过 PROJECT_CHARTER.md 后必须删 governance/charter.lock 再跑 validate，让锁按新章程重新生成

## 主张

`evidence-ledger` 模板里的 `scripts/validate_status.py` 把 `governance/PROJECT_CHARTER.md` 的
sha256 写进 `governance/charter.lock`，作为「章程未被悄悄改动」的守卫。所以**获批地改章程之后**，
正确收口顺序是：先在 `governance/DECISIONS.md` 记决议 → 改 `PROJECT_CHARTER.md` →
`rm -f governance/charter.lock` → `python3 scripts/validate_status.py`
（脚本会打印 `[init] charter.lock 已生成: <sha256 前 16 位>...`，随后 `== 校验通过 ==`、`VALIDATE_EXIT=0`）。
不删锁就重跑，锁里还是旧章程的哈希，与当前章程不一致，校验会把这次改动当成未经批准的修改。

## 为什么

锁是「档位语义/门禁数字只能改在章程里，且改动要留痕」的机械执行点：`STATUS.yaml` 的档位枚举正是
从章程的 `STATUS_LEVELS` 区块读出、并被这把锁哈希锁住的，直接改 `STATUS.yaml` 或改脚本都绕不过它。
本次实测两次生成出不同的锁哈希（`44389e9a…` → `cf29df41…`），说明锁确实跟章程内容走，不是一次性常量；
改章程（本次场景是把章程里写死的门禁计数 `ctest --test-dir build 30/30` 更新为当次实际门禁）之后，
旧锁必然失配，删除重生成是设计内的批准动作，而不是绕过校验。

## 证据（切片命令 ↔ 结果，逐字；切片对长输出有截断）

- 首次建立治理目录时生成锁：
  `$ cd /Users/zodyne/Dev/algommw && mkdir -p evidence/inventory/p0-governance && python3 scripts/validate_status.py > .../validate.log 2>&1; ...`
  ↳ `validate=0 report=0 [init] charter.lock 已生成: 44389e9ad2dca5f4... == 校验通过 == --- report --- ...`
- 改章程后删锁重建：
  `$ cd /Users/zodyne/Dev/algommw && rm -f governance/charter.lock && python3 scripts/validate_status.py; echo "VALIDATE_EXIT=$?"; python3 scripts/gen_report.py ...`
  ↳ `[init] charter.lock 已生成: cf29df413fd334e2... == 校验通过 == VALIDATE_EXIT=0`
- 同批上下文：紧邻的命令是 `tail -30 governance/DECISIONS.md` 与
  `grep -n "ctest --test-dir build 30/30" governance/PROJECT_CHARTER.md`——即「查决议 → 找章程里写死的门禁数字 → 改章程 → 重生成锁」。

## 边界 / 反例

- 本条只覆盖「锁是 validate_status.py 首次运行/删锁后自动生成的章程哈希」这一机制；锁的失配报错文案
  来自 `~/.claude/skills/evidence-ledger/scripts/validate_status.py` 的 err 分支（`…与 charter.lock 不一致（疑似未经批准的修改）…
  删除 charter.lock 后重跑本脚本会以当前内容重新生成锁`），本次切片只保留了删除后重建成功的那一段，没保留失配报错本身。
- 删锁 = 宣布「这次章程改动已获批」；未经人审就删锁重生成，等于把那道守卫自己关掉。先有 DECISIONS 记录再删。
- 哈希前 16 位只是 `[init]` 打印的摘要，不要拿它当完整校验值；判一致用脚本退出码，不要手抄前缀。
- 换项目/换 skill 版本时锁的算法与路径以当次脚本为准（模板可能演进），不要把 `charter.lock` 当手写配置文件去编辑。

## 失败信号（未来命中即该想起本条）

- 改了 `PROJECT_CHARTER.md` 后校验报「与 charter.lock 不一致 / 疑似未经批准的修改」，第一反应是去改脚本或改 `STATUS.yaml`。
- 想手工编辑 `governance/charter.lock` 让它对上新章程。
- 章程里的门禁数字（如 `30/30`）已经和当次实跑（`36/36`）不符，却没人意识到要连锁一起重新生成。
