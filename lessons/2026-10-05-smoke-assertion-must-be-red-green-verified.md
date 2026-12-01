---
id: smoke-assertion-must-be-red-green-verified
type: lesson
status: candidate
scope: global
domain: testing
tags: [smoke-test, assertion, gate, probe, red-green]
triggers:
  - "给 smoke/自检脚本新增『植入坏内容应报 FAIL / 说明性文档不应报 FAIL』这类门禁断言"
  - "断言所在用例会创建并清理探针文件，断言却在探针清理之前执行（失败信号：实得 FAIL 与预期相反）"
  - "grep -q 的匹配模式与工具真实输出的字段顺序不一致，正确行为也匹配不上（失败信号：实得 PASS 但断言仍红）"
  - "新增门禁断言后没有先让它随输入红/绿翻转一次，就靠全绿收工"
  - "smoke 输出里『实得』与期望相反，想先去改被测门禁"
created: 2026-10-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:2a5c9cfe-7ff2-46f2-800e-c160ffe842a5
last_verified: 2026-10-05
superseded_by: null
schema_version: 1
related: [grep-lint-gate-calibrate-before-enforce, falsifiable-probe-for-type-tightening, check-expected-state-must-flip-with-design-decision]
---

# 给门禁加 smoke 断言：观测点放在探针清理之后，模式照抄真实输出字段顺序，并先看它红一次

**主张**：新增一条「植入探针应报 FAIL / 说明性文档不应报 FAIL」的门禁断言时，两处接线错误会让断言
与被测行为脱钩：① 断言在**探针清理之前**执行，看到的 FAIL 其实是残留探针触发的；
② `grep -q` 模式没按工具真实输出的**字段顺序**写（把 `PASS` 标写在检查名之后），行为正确也匹配不上。
正确做法：断言排在清理之后，模式直接取自一次真实输出，且新增断言要让它随正/负两态各红/绿一次再收工。

## 证据（本会话切片，命令 ↔ 结果）

1. 加入 K19b 后 smoke 报错：
   `✗ K: §4.4 判据误报文档 (实得: [FAIL]  19. 无 prompt 明文录制 …: zz_capture_probe.md → git rm`
   —— 根因是断言跑在 `zz_capture_probe.md` 还没清掉的时刻。
2. 把 K19b 挪到清理之后：`ok: K19b 已挪到清理之后 ✓ K: 植入录制报 FAIL（§4.4 红线） ✗ K: §4.4 判据误报文档 (实得: [PASS]  19. 无 prompt 明文录制 …)`
   —— 行为已正确 PASS，断言仍红，因为模式写的是 `'19. 无 prompt 明文录制.*PASS'`。
3. 改成照抄真实输出顺序：`sed -i '' "s|grep -q '19. 无 prompt 明文录制.\*PASS'|grep -q '\[PASS\].*19\\. 无 prompt 明文录制'|" …`
   → `✓ K: 植入录制报 FAIL（§4.4 红线） ✓ K: 文档提到裸词不误报（§4.4 判据打画面不打说法）`
4. 收口提交：`fix(smoke): K19b 断言两处笔误（探针时序 + grep 方向）`。

## 边界 / 反例

- 这是**断言接线**问题，不是被测门禁的问题：两次红都发生在门禁输出正确/可解释时。
  把「实得」当真，就会去改没有坏的判据。
- 模式直接照抄「实得」行（含 `[PASS]` 前缀与空格）是本次的解法；不同工具输出字段顺序不同，
  本条不给通用模式，只给「先拿真实输出核对」这一步。
- 只覆盖「探针型断言 + grep 匹配」这一种 smoke 形态；两处笔误都是被 smoke 的「实得」输出
  暴露的，本次没有做额外的红/绿演练记录。
