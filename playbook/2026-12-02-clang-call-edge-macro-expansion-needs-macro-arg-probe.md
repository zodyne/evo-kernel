---
id: clang-call-edge-macro-expansion-needs-macro-arg-probe
type: lesson
status: validated
scope: global
domain: static-analysis
tags: [clang, ast, call-edge, macro-expansion, verification]
triggers:
  - "逐条核验 C 代码直接调用边，UNVERIFIED 大量集中在源码里写成宏调用的位置（失败信号：macro=true 的条目几乎全 UNVERIFIED）"
  - "CallExpr 的 range.begin.spellingLoc 落在宏定义或宏使用处，按名字匹配不到被调函数"
  - "clang AST 调用边核查覆盖率卡在四成，想判断剩余 UNVERIFIED 是数据缺失还是方法不对"
  - "要给宏包装的 log/assert/register 类调用补一条可判定的核验路径"
created: 2026-12-02
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23554-dfe1-70a5-aa8a-8e4dbe57244a
last_verified: 2026-12-02
superseded_by: null
schema_version: 1
related: [multi-candidate-tu-missing-header-is-not-disproof]
---

# 宏展开处的调用边用普通名字/位置匹配核不出来，要单独跑宏实参探测

## 主张（一句话）

在 Clang AST 上逐条核验「调用者 → 直接被调函数」时，位于宏展开里的调用点会系统性落在 UNVERIFIED；必须另跑一个**宏实参探测**（把宏展开后的实参落成 AST 再解析被调函数），而不是继续调名字匹配的阈值。本次补跑后 CORRECT 从 43 升到 74、UNVERIFIED 从 57 降到 26。

## 为什么

宏调用在 AST 里的 CallExpr 位置指向宏使用处/宏定义处，而不是展开后那一行源码；按 `spellingLoc` 取文件名+行号再和源码文本对齐，会得到「位置对得上但函数名对不上」或「该行没有直接调用」的结论。这类条目的共同特征在审计产物里可直接看出来：**macro=true 的条目 39 条里 34 条 UNVERIFIED，macro=false 的 61 条里 38 条 CORRECT**。也就是说缺口不是随机分布的，是集中在宏这一类；继续用同一种匹配方法只会把同一批条目反复判成 UNVERIFIED。

## 证据（切片命令 ↔ 结果，逐字；长输出有截断）

- 首轮审计的分组统计：
  `python3 -c '... review.json ... macro ...'`
  ↳ `macro Counter({('CORRECT', False): 38, ('UNVERIFIED', True): 34, ('UNVERIFIED', False): 23, ('CORRECT', True): 5})`
- 宏调用点的 AST 形态（CallExpr 的 range 带 spellingLoc）：
  ↳ `{ "id": "0x145040348", "kind": "CallExpr", "range": { "begin": { "spellingLoc": { "offset": 1434…`
- 补宏实参探测后：
  `python3 .atlas-gates/m1-evidence-repair/macro_arg_820.py`
  ↳ `{'CORRECT': 74, 'ERROR': 0, 'UNVERIFIED': 26}`
- 同轮 `annotate_v2.py` 复算一致：↳ `{'CORRECT': 74, 'ERROR': 0, 'UNVERIFIED': 26} remaining multi 22 …`

## 反例 / 边界

- 切片只证明了「macro=true 与 UNVERIFIED 强相关」以及「补宏实参探测后 CORRECT 上升」，没有留下宏实参探测脚本内部实现，也没有逐条对照证明每个 macro 条目都由这一步转正——引用本条时应重跑该脚本确认，而不是假定所有宏边都已解决。
- 剩余的 26 条 UNVERIFIED 里还有多候选 TU、缺头文件等其他原因，不能都归给宏。
- 反过来，宏展开处的边核不出来也不代表调用不存在；本条只否定「用名字匹配判它不存在」。
