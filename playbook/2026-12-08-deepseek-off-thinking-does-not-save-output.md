---
id: deepseek-off-thinking-does-not-save-output
type: fact
status: validated
scope: global
domain: harness-config
tags: [deepseek, thinking, reasoning, output-tokens, benchmark]
triggers:
  - "想把 thinking 设成 off 来省 output token / 降成本"
  - "看到 off 档 reasoning_tok=0 就断定它比 high 便宜"
  - "同一题 off 档 completion 一次 448 tok、一次 1 tok（失败信号：以为探针坏了）"
  - "比较 reasoning 档位的耗时/Token，每档只跑了一次"
  - "关思考后回复里出现大段 step-by-step 推演"
created: 2026-12-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a2361e-02f2-71ad-b547-5d748fa2106f
last_verified: 2026-12-08
superseded_by: null
schema_version: 1
related: [deepseek-reasoning-effort-levels-mapping, pi-context-counts-reasoning-content, deepseek-reasoning-max-eats-output-budget-length]
---

# thinking=off 不省 output：推理被搬进正文，且 completion 方差极大

## 主张

关掉 thinking（off）只让 `reasoning_tok` 归零，不等于省 output。同一道题上，off 档的正文会承接推演：completion 448/481 tok（另一次只 1 tok），比 high 档正文 191/216 tok 还长；high 的 reasoning 也才 189/214 tok。所以"off 更省"不成立，看档位开销必须按 reasoning + completion 的总 output 算。

## 证据（2026-12-02 会话，同一题、temperature 0、max_tokens 8192、非流式）

- off 单次：
  `off wall=6.6s completion=464 reasoning_tok=None reasoning_chars=0 answer="Let's go step-by-step.  We want integers ..."`
  → reasoning 通道为 0，但推演出现在正文里。
- off n=3：
  `off wall [6.4, 6.3, 9.8] reason_tok [0, 0, 0] compl_tok [448, 481, 1] ans ["Let's go ste", "Let's go ste", '466']`
  → 两次把推理写进正文（448/481 tok），一次直接给答案（1 tok）；耗时也有一次 9.8s 对 6.3/6.4s。
- high：
  `high wall=6.3s reason_tok=189 compl_tok=191 ans='401'`
  `high wall=7.1s reason_tok=214 compl_tok=216 ans='401'`
  → 总 output ≈380–430 tok，与 off 的 448/481 同量级。
- 末条 assistant 自述口径：同一个题、temperature 0、max_tokens 8192、非流式、每档 n=3~4。

## 规则

- 比较档位成本用 `reasoning + completion` 总 output，不要只报 `reasoning_tok`；off 的"归零"只是换了通道。
- 每档至少 n=3：off 的 wall 出现 9.8s（另两次 6.3/6.4s），单次采样会把网关抖动算到档位头上。
- 想要短输出不能靠 off：off 的行为在"大段推演"和"直接给答案"之间跳（448/481 vs 1 tok）。

## 边界

- 单网关（nanoradar）、单模型、单题，数字不能外推到别的 provider/模型。
- 探针把 `completion` 与 `reasoning` 分开打印，但两者是否在计费口径上重叠未核对；本条只并列引用读数。
- off 那次 1 tok 也可能是截断/异常，未复现；不影响"off 不保证省 output"这个结论。
