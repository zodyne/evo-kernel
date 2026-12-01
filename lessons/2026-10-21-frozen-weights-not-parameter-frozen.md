---
id: frozen-weights-not-parameter-frozen
type: lesson
status: candidate
scope: global
domain: signal-processing
tags: [online-em, model-weights, bias, code-audit, embedded]
triggers:
  - "核实点云/嵌入式推理内核在运行期是否修改模型参数（MLP 权重、bias、阈值）"
  - "结论里准备写『权重只读，所以 EM 不碰参数』（失败信号：把权重冻结外推成参数冻结）"
  - "同一算法有 Python 训练/推理路径与 C 判决内核两套实现，要判断参数可变性"
  - "反证 agent 对 frozen-weights 给出 refuted=false，准备据此放行整段『参数不变』表述（失败信号）"
  - "审在线 EM 到底更新哪些量（权重 / xBias0 / 门限），担心 Python 侧结论不能代表 C 侧"
created: 2026-10-21
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:cf23bf52-5e3f-4eba-a4ae-c93023d7e48c
last_verified: 2026-10-21
superseded_by: null
schema_version: 1
related: [online-em-threshold-median-mstep-avoids-feedback, composite-claim-verdict-per-target, multi-agent-audit-claim-reconcile]
---

# 「权重只读」不等于「EM 不碰参数」：C 判决内核仍写 xBias0

## 主张

`MLP 权重在运行期只被读取` 只是「权重」这一个对象的结论，不能升级成「在线 EM 不修改模型参数」。本系统的 C 判决内核在 `embedded/c99/pcf_decision.c:406` 把 `pxModel` 的值写入 `pxFrame->xBias0[ulO]`，即 bias 参数在 C 路径上会被更新。审计「运行期是否改模型」必须按参数对象（权重 / bias / 门限）和实现路径（Python / C）分别枚举写入点，再下结论。

## 为什么

权重冻结与参数冻结是两个命题，而且不同实现路径的参数更新点并不共享。Python 训练/推理路径只读权重，只能证明该路径不写权重；C 判决内核另有 bias 写入，说明在线自适应在推理期确实改参数。把两者合并成一句「EM 完全不碰参数」，会让一个为真的子结论（`frozen-weights refuted=false`）掩护一个为假的合并表述——本会话正是这样：三条子结论全部未被反证，反证者却抓到了汇总句里的这处过头表述。

## 证据（切片命令 ↔ 结果，逐字；长行按切片截断）

读取核验 agent 产出的判决（`python3 - <<'PY'` 内 `json.load(open(...))`）：

```text
== VERDICTS ==  ### frozen-weights  refuted=False reason: 亲查代码后未找到反例，结论的核心成立：MLP 权重在 Python 路径与 C 路径运行期都只被读取，从未被写入；每帧真正变
```

末条 assistant（切片原样，末行在 `pxModel-` 处截断）：

````text
核验回来了：10 个 agent，三条关键结论**全部未被反证**（`refuted=false` ×3）。但反证者抓到我上一条的一处**过头表述**，先更正。

## 我上一条说错的地方

我说「EM 完全不碰参数」——**在 C 内核里这不对**。看 `embedded/c99/pcf_decision.c:406`：

```c
pxFrame->xBias0[ulO] = pxModel-
```
````

即：`refuted=false` 的判定只覆盖「权重从未被写入」；同一 verdict 的「每帧真正变」在「变」字后被切片截断。紧接着的修正给出 C 内核的赋值点，左值明确是 `pxFrame->xBias0[ulO]`，右值以 `pxModel-` 开头（截断，未见全貌）。

## 边界 / 反例

- 切片只显示一个写入点和一个 `refuted=false` 判决；**没有**展示该写入的触发条件、执行频率、是否所有配置都走该路径。不能据此断言 `xBias0` 每帧必写，也不能断言 C 内核还改了别的参数。
- 反向同样成立：C 内核写 `xBias0` 不能用来否认「权重只读」。两条结论可以同时为真，本条反对的是把它们合并成「参数不变」。
- 切片没有给出 Python 侧写入点的完整搜索结果，也没有给出 C 内核其它字段的写入点清单；本条只主张取证口径，不主张 PCF 参数可变性的完整结论。
- 本条不评价在线 EM 的算法正确性，只评价「运行期是否改参数」这一类断言的取证方式。

## 失败信号（未来命中即该想起本条）

- 报告标题或结论写「frozen weights / 权重只读」，正文却滑到「EM 不碰参数 / 参数不变」。
- 多条子 claim 全部 `refuted=false`，就把合并后的那句话直接发布，没有单独核对合并句覆盖了哪些参数类和哪些实现路径。
- 参数可变性只在 Python 目录里 grep 写入点，C 内核只看了函数名、注释或「权重只读」的旧结论。
- 用「没有找到反例」替代「枚举了所有写入点」。
