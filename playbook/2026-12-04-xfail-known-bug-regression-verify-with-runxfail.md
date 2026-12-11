---
id: xfail-known-bug-regression-verify-with-runxfail
type: lesson
status: validated
scope: global
domain: testing
tags: [pytest, xfail, regression, known-issue, runxfail]
triggers:
  - "给尚未修复的已知缺陷补 pytest 回归用例，标 @pytest.mark.xfail"
  - "pytest 汇总里只看到 xxx / xfailed，分不清是『缺陷还在』还是『断言写错 / 已悄悄修好』（失败信号）"
  - "xfail 用例占了套件的一截，准备据此写『已知问题清单仍成立』"
  - "新增了一批预期失败用例后要交差，需要证明它们不是空转"
  - "同一文件里 xfail 与普通用例混跑，看不出 x 对应哪条缺陷"
created: 2026-12-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23793-f3dc-7040-bfb4-b8213e0bb6bd
last_verified: 2026-12-04
superseded_by: null
schema_version: 1
related: [pytest-importorskip-guard-green-means-skipped]
---

# xfail 标记的已知缺陷回归用例，要再用 `--runxfail` 跑一遍确认它真的在失败

## 主张

给尚未修复的缺陷写回归用例并标 `@pytest.mark.xfail` 后，常规 pytest 输出里它们只显示成一个 `x`——这只说明"它失败了"，不区分"缺陷还在"和"断言写错 / fixture 取不到数据 / 失败原因根本不对"。必须再用 `pytest <file> --runxfail` 跑一次，看到这些用例**真的 FAIL 且 traceback 落在缺陷本身**，才可以说"xfail 标记的是真实的已知缺陷"。

## 为什么

`xfail` 的语义是"预期失败"，pytest 只检查"失败了没有"，不检查"为什么失败"。于是断言写反、fixture 拿不到数据、依赖缺失，都会被安静地记成一个 `x`，套件整体仍然是绿的，而你以为自己钉住了一条缺陷。`--runxfail` 把标记摘掉，让这些用例按普通用例执行，失败就会带着 traceback 显式报出来——原因对不对，一眼能看。

## 证据（切片命令 ↔ 结果）

- 常规跑只看到 x：`cd ../algommw && PYTHONDONTWRITEBYTECODE=1 python3 -m pytest python/tests/py/testpair.py python/tests/py/testpairr19.py -q -rx -p no:cacheprovider` ↳ `.......................................xxx   [100%] =========================== short test s…`；另一轮 `testpairr19.py` 打头时是 `xxx.........................`。
- 摘掉标记后确实在失败：`cd ../algommw && PYTHONDONTWRITEBYTECODE=1 python3 -m pytest python/tests/py/testpairr19.py --runxfail -q -p no:cacheprovider` ↳ `✗ FFF   [100%] =================================== FAIL`（3 条全 FAIL，与常规跑的 3 个 x 一一对应）。
- 用例本身是带原因的：`rg -n 'xfail|^def test_|^class .*Error' python/tests/py/testpairr19.py` ↳ `15:class PairAuditFailure(AssertionError): 39:@pytest.mark.xfail( 42:def test_rescue_cannot_publish_an_unconfirmed_high_…`——异常类名与用例名都指向"rescue 把未确认的高点发布出去"这条缺陷，而不是环境缺依赖。

## 边界 / 反例

- `--runxfail` 只证明"它失败"，不证明"它因为正确的原因失败"；要锁原因仍得在用例里断言具体异常类型/消息（本例的 `PairAuditFailure` 就是这个作用）。
- 别把 `--runxfail` 放进日常 CI：它会把已知缺陷当失败报，套件永远红；它是一次性核对工具。
- 反过来也要盯 `xpassed`：缺陷被修好后，非 strict 的 xfail 用例会从 `x` 变成 `X`（xpass）而不再算失败；要让它强制暴露就标 `strict=True`。用 `-rx` 看 short summary 才能发现。

## 失败信号

- 套件全绿，但汇总行里 `xfailed` 的条数等于你新加的用例数，且从未单独确认过它们失败。
- `--runxfail` 下 FAIL 的条数少于常规跑的 `x` 条数（说明有 xfail 用例没被收集，或标记没生效）。
- `--runxfail` 的 traceback 停在 `ImportError` / fixture 报错 / 断言写反，而不是缺陷本身的那条断言。
