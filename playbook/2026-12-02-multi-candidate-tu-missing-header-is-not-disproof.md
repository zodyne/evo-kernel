---
id: multi-candidate-tu-missing-header-is-not-disproof
type: lesson
status: validated
scope: global
domain: static-analysis
tags: [clang, compile-db, translation-unit, probe, evidence]
triggers:
  - "同一调用点在编译库里对应多个候选 TU，逐一编译探测时其中一个报 fatal error: 'xxx.h' file not found"
  - "调用边核验结果里有条目『一个候选支持、另一个编不过』，准备把该边判成不存在或判成已验证"
  - "快照 DB 里有 tu_key / 贡献 TU，但探测脚本按候选序号猜，没把两者对上"
  - "跨仓库/子模块代码（如 thirdpart/lwip）在探测时缺 include 闭包，编译失败被当成反证"
created: 2026-12-02
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23554-dfe1-70a5-aa8a-8e4dbe57244a
last_verified: 2026-12-02
superseded_by: null
schema_version: 1
related: [clang-call-edge-macro-expansion-needs-macro-arg-probe, link-image-elf-suffix-only-filter]
---

# 候选 TU 因缺头文件编译失败，只能记「未闭合」，不能当调用边的反证

## 主张（一句话）

当一个调用点在编译库里有多个候选 TU 时，某个候选因 `fatal error: 'lwip/opt.h' file not found` 这类 include 闭包缺失而编不过，只能说明这次探测的准备不完整，不能推出「这条调用边不存在」或「另一个候选才是对的」；正确做法是先把快照里贡献该边的 TU key 映射到候选序号，再对该 TU 做定向探测，映射不出来的条目保持 UNVERIFIED。

## 为什么

探测式核验（把源文件按候选 TU 的命令行重编一遍）成立的前提是「该 TU 能完整解析」。缺头文件时编译器在预处理阶段就停了，根本没走到调用点，输出的失败与调用边无关；把它当作反证，等于用「我的环境不全」去否定「代码里有这条边」。本次 22 条未闭合全部是这个形态：每个调用点两个编译库候选，一个能支持、另一个卡在 lwIP 头文件上，而快照贡献 TU key 到候选序号的映射还没做，所以既不能判真也不能判假。

## 证据（切片命令 ↔ 结果，逐字；长输出有截断）

- 探测失败的形态（逐候选统计）：
  `python3 -c '... Path(".../probe-v2") ...'`
  ↳ `1 /Users/zodyne/Dev/maw0101_1.36/thirdpart/lwip/src/core/mem.c:56:10: fatal error: 'lwip/opt.h' file not found 2 /Users/…`
- 末条 assistant 对未闭合原因的汇总：22 项各有两个编译库候选，逐一探测后「一个支持、另一个因缺少 lwIP 头文件未能完整解析」，且**尚未将快照贡献 TU key 映射到候选序号**；4 项是原参数下 Clang 解析不完整。
- 编译库本身能给出 TU 级信息（说明映射有据可依）：
  `sqlite3 ... facts.snapshot.db` 查 `translation_units` 表 → 列出 `(id, variant_id, tu_key, …)` 列；
  `... db hashes [('a53', '/Users/zodyne/Dev/maw0101_1.36/...` 给出各变体的文件 sha256。

## 反例 / 边界

- 如果该候选 TU 在补齐 include 路径（工具链 sysroot、`-isystem`）后仍编不过，那才可能是 TU 配置或代码本身的问题，此时失败才有判据价值。
- 本条不主张「多候选一律不能判」：一旦 TU key 映射完成，定向探测成功即可判 CORRECT；失败也可判 ERROR。禁止的只是拿「缺头文件的失败」直接下结论。
- 映射本身也可能失败（TU key 与候选序号对不上），那种情况应显式标 UNVERIFIED 并写进报告的覆盖边界，而不是静默取第一个候选。
