---
id: doctor-check-removal-needs-smoke-reference-sweep
type: lesson
status: candidate
scope: global
domain: verification
tags: [doctor, smoke, self-check, orphan-assertion, teardown, grep]
triggers:
  - "删除/退役自检脚本（doctor）里的某个检查项"
  - "自检项的编号与文案被 smoke/测试断言硬编码引用"
  - "删了检查项后 smoke 变红，报错却指向已不存在的检查项（失败信号）"
  - "重编号自检项前要确认还有谁引用旧编号"
  - "退役一个功能时同步清理由它产生的自检项与测试断言"
created: 2026-10-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b1aa-8483-73b1-bdd8-c2cc6d20a4c5
last_verified: 2026-10-10
superseded_by: null
schema_version: 1
related: [check-expected-state-must-flip-with-design-decision, retire-doc-scan-residual-refs]
---

# 自检项的编号/文案是测试的隐式 API：删检查项前先 rg 编号与文案清引用

**主张**：部署自检（doctor 这类带编号的输出）与 smoke/测试之间，检查项的**编号与文案**事实上构成了一组隐式 API——测试会按编号 grep 自检输出（本次实例是 `test/smoke.sh:715` 的 `grep -q '16. Hermes hooks adapter 副本'`），还会有一整块夹具/断言围绕该检查项。删除或重排检查项时若不先全仓 rg 编号与文案，会留下**指向已不存在检查项的孤儿断言**：smoke 变红，而失败信息指向一个刚被删掉的东西，容易被误诊为被测程序坏了。

**为什么**：编号是字符串匹配的锚点，删除检查项不会触发任何编译/解析错误，只会让 `grep -q` 静默失配。检查项文案里往往嵌着具体技术名（如 `Hermes hooks adapter`），rg 文案能连带找到按内容而非编号写的断言与夹具。清理顺序应是「先搜引用 → 再删检查项 → 同步删断言/夹具 → 跑 smoke 复核」，而不是反过来。

**证据（2026-09-18，命令 ↔ 结果）**：
- 删前定位引用（改编号还是删由引用面决定）：`rg -n "add\(7,|add\(16,|'7\.|'16\.|16\. Hermes|7\. Hermes|h7|h16" bin/evo test` → 命中 `test/smoke.sh:715:{ echo "$DOC" | grep -q '16. Hermes hooks adapter 副本'; } \`。
- 随后删除 `check 7（1229 字符）与 check 16（1638 字符）`。
- smoke 侧同步三处：删退役说明+夹具 `A=235 字符`、删 `K4/K7/K7b`（`B=837 字符`）、再删「引用已移除 check 16 的孤儿块」`348 字符`（`已删孤儿块 348 字符（引用已移除的 check 16）`）。
- 过程中 smoke 红过：`✗ K: doctor --full (rc=1; 结果: FAIL (12 PASS / 4 WARN / 1 FAIL))`；引用清理完成后 `PASS=147 FAIL=0`。

**反例 / 边界**：
- 检查项被**保留但改了预期值**是另一类问题（旧预期把新状态报成异常，见 `check-expected-state-must-flip-with-design-decision`），本条针对的是「检查项本身被删除」。
- 不只是测试：README / primer 里也可能按编号指该项（本次 `primer.md:43` 就写了「doctor 第 16 项继续比对副本」），文档侧的残留引用扫描见 `retire-doc-scan-residual-refs`。
- 若该库约定「编号不回收」（删掉留空号），那么重编号就更危险，容易把别人按旧编号写的引用悄悄指到新项上。
