---
id: callsite-count-includes-prefix-sibling-function
type: lesson
status: candidate
scope: global
domain: code-audit
tags: [grep, substring, counting, call-site, conformance-audit]
triggers:
  - "复核 PLAN/报告/审查结论里『某函数有 N 处调用 / 需要改』这类影响面数字"
  - "用 `rg <函数名>` / `rg -c` 的子串计数给 C/C++ 调用点或迁移影响面出数"
  - "函数名是另一个函数的真前缀（vMatMul 与 vMatMulABt），计数出现包含关系（失败信号）"
  - "原始匹配数里混进了函数定义行，把匹配数当调用点数引用（失败信号）"
  - "符合性审计里要对『10 处 / 15 处 / 17 处』这组数字判 confirm 还是 refuted"
created: 2026-10-06
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3e6-0bf7-7475-af70-36950ed2e482
last_verified: 2026-10-06
superseded_by: null
schema_version: 1
related: [nm-t-underscore-count-includes-mangled-symbols, void-cast-search-matches-void-param-list, libm-shadow-guard-impact-needs-ast-overload-resolution, static-audit-regex-must-pin-function-signature]
---

# 用函数名子串数调用点，会把真前缀兄弟函数与定义行一起算进去

## 主张

在 C/C++ 源码里用函数名的**子串**（`rg 'vMatMul'`）统计调用点时，命中集合至少混两类非调用点：① **以该函数名为真前缀的兄弟函数**——`vMatMulABt` 的每一行都含 `vMatMul`；② **函数定义行**（以及声明行）。所以「有 N 处 vMatMul 调用」必须先按 `\bname\s*\(` 一类的边界模式分解、把定义行与兄弟变体单独分类后再报数；`rg -c`/`--count-matches` 的原始数字只能当「名字出现在几行/几次」，不能当调用点数引用。

## 为什么

子串匹配没有 token 边界概念，也没有语法角色概念：`vMatMulABt` 是独立 API（与 `vMatMul` 并列，见 PLAN.v1.md:213 把两者并列描述为同一组位中性约束），但在文本上与 `vMatMul` 的命中不可区分；定义行（`void vMatMul(...)`）是同一个符号的落点，不是它的消费者。两者方向相反（一个是被调用的兄弟、一个是被定义者），却都会把「调用点数」抬高。迁移影响面、改名清单、位中性审查都直接吃这个数字，虚高会原样进 PLAN/报告。

## 证据（本会话切片，命令 ↔ 结果逐字）

本会话在复核另一个 agent 的发现（末条 assistant 逐字：`Verdict: \`confirmed\` (severity \`major\`) — the other agent is right; I could not refute it.`，其复核表第一项检查即 `rg -c 'vMatMul' core/src/dpu/track/uni...`）。切片保留的计数证据：

- `rg -c 'vMatMul' core/src/dpu/track/unit.c` ↳ `15 ---exit=0`
- 同文件按调用形态分解：`rg -n 'vMatMul' --count-matches core/src/dpu/track/unit.c` + python 逐形态统计 ↳ `15 --- all: 15 call( 10 ABt( 5`
  —— 即 unit.c 的 15 处里，**只有 10 处是 `vMatMul(`，另 5 处是兄弟函数 `vMatMulABt(`**。
- 全树同口径：`rg -n 'vMatMul' core/src --glob '!**/.cache/**' --count-matches` ↳ `core/src/math/matrix.c:2 core/src/dpu/track/unit.c:15 === total matches === 17`
  —— 原始总数 17 ≠ 调用点数：matrix.c 的命中是定义侧（`rg -n --no-ignore --hidden 'vMatMul' core/src` ↳ `core/src/math/matrix.c:13:void vMatMul( const Real_t *pxA, ...`），且 matrix.c 头注释自述是「从 unit.c 抽出的 EKF 用矩阵/马氏距离原语……公式逐字搬迁(byte-identical)」。
- 兄弟函数是独立 API 的旁证：全仓 grep ↳ `./PLAN.v1.md:213:- \`vMatMul\`/\`vMatMulABt\`：单累加器、\`l\` 升序、**不展开不重排**（FMA 会改位）。`
- 审计对象引用同一名字：`rg -n 'M15|vMatMul|17 处|模板定维' PLAN.md` ↳ `42:| \`vMatMul( p, p, p, R, K, C )\` 运行期维度 | \`Mat_t<R,C>\` 模板定维，错配不...`（切片在此截断，未保留 PLAN 侧完整声称与末条结论细节；本条只锚定可逐字复核的计数证据）。

## 反例 / 边界

- 没有包含关系的函数名不会触发①（判据是名字间的真前缀关系）；定义行②则总是存在，除非显式排除。
- 若计数意图本来就是「两个函数的总和」（如整族迁移的工作量），15 是正确口径——错的是把它标成「`vMatMul` 的调用点数」。**先定语义（单个函数 / 名字族 / 调用点）再选模式**。
- `\b` 边界能挡住 `vMatMulABt`（`A` 是 word 字符），但挡不住定义行；定义行要么按行首签名模式排除，要么单独列一类。
- 与 `nm-t-underscore-count-includes-mangled-symbols` 的区别：那条是 nm 输出上两个**模式**的前缀包含（` T _` 吞 ` T __Z`），本条是**源码里单个符号名**被兄弟函数名包含，以及定义/调用角色混淆；与 `void-cast-search-matches-void-param-list` 的区别：那条错在语法角色（参数表 vs 强制转换），本条错在符号边界。
- 切片截断了 `--count-matches` 的全树逐文件输出与 PLAN.md:42 整行；凡依赖被截断部分的引用（例如「PLAN 到底声称 17 处还是 15 处」）不在本条断言范围内。

## 失败信号（未来命中即该想起本条）

- 报告写「`vMatMul` 有 15 处调用」，但 15 里含 5 处 `vMatMulABt(` 或含定义行。
- 影响面数字与另一口径（按 `\bname\s*\(`、剔除定义行）算出的数对不上，却直接采信大的那个。
- 复核别人给的「N 处调用」时只重跑 `rg -c <name>`，没有做符号分解。
