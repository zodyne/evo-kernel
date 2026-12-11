---
id: shift-round-combo-matrix-locate-rounding
type: lesson
status: validated
scope: global
domain: matlab-porting
tags: [fixed-point, rounding, floor, 对拍, matlab-python, dbf, 定点]
triggers:
  - "移植的定点/DBF 链大批单元固定差 1（1 LSB），不确定参考实现是 floor、round 还是 trunc"
  - "移位与取整耦合在同一步，逐个改实现重跑一次太慢，想一次定死取整语义"
  - "准备给候选实现只报一个总失配数（matmul 325 / loop 237 / doublecast 247）来选语义"
  - "组合矩阵里有几列在所有行都非 0，怀疑那不是取整问题（失败信号：整列不随写法变化）"
  - "定点对拍输出形如 floor round 0 86 0 48 0 75 0，要判断下一步改哪一步"
created: 2026-12-07
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23679-86c1-73b6-b1a4-417ff8b7eb19
last_verified: 2026-12-07
superseded_by: null
schema_version: 1
related: [fft-butterfly-split-shift-per-stage, matlab-fixed-fft-int64-accumulator, oracle-mismatch-contradiction-vs-underdetermined]
---

# 用「移位写法 × 取整写法」组合矩阵 + 按列读，一次定位参考实现的取整语义

## 主张

反解「移位/缩放之后怎么取整」这类定点语义时，别一次只改一种写法对拍，也别只看一个总失配数；把两个轴的
候选做成交叉矩阵（floor / round / trunc × floor / round / trunc），**9 组都在同一批 case 上跑，每行打印
逐组失配数**。读法关键在**看列不看总数**：

- 某一列只在非对角行变大、对角行归零 → 这一组由「取整方式」决定，对角那一格就是参考实现的语义；
- 某一列**在各行都是同一个非 0 值**（不随取整写法变） → 它跟取整无关，是另一个 bug 或夹具问题，先别动取整代码。

本例：`floor × floor` 七组全 0，`floor × round` 出现 86/48/75，`floor × trunc` 84/48/90，`round × floor` 147，
即参考实现的取整是 floor。

## 为什么

取整写错的表现是"每个单元差 1"，与单位换算、缩放常量、饱和顺序错误的症状几乎一样；单跑一个候选只能得到
"对了/没对"，得不到"错在哪一步"。做成矩阵后，同一批输入上 9 条路径的失配分布同时可见，**差异只出现在某些列**
就把"取整语义"与"别的语义"分离开。只报总失配数（本会话另一处是 `matmul 325 / loop 237 / doublecast 247`）
也能排出"谁更接近"，但仍然说不清差在哪个环节。

## 证据（切片命令 ↔ 结果）

同一份 `tests/dbf_agent_analysis.py` 两次输出（列 = case 组）：

```
floor floor 0 0 0 0 0 0 0    floor round 0 86 0 48 0 75 0    floor trunc 0 84 0 48 0 90 0    round floor 0 147 0 0 0 90 0 ...
```

早前同一矩阵（换夹具前）：

```
floor floor 0 0 0 0 40 0 30    floor round 0 86 0 48 40 75 30    floor trunc 0 84 0 48 40 90 30    round floor 0 147 0 0 40 90 ...
```

- 第 2/4/6 列：`floor` 行恒 0，换 round/trunc 后变 86/48/75、84/48/90 —— 这两次运行之间数值完全不变，
  说明差异只由取整写法决定（可复现的判别列）。
- 第 5/7 列：早前矩阵的前三行里都是 40/30（与取整写法无关），换夹具后同一矩阵这两列一起归零 —— 典型"整列
  不随写法变化"的独立缺陷，不该算在取整头上。
- 同期另一个候选矩阵只给总数：`matmul 325 loop 237 doublecast 247`，能排序不能定位。

## 边界 / 反例

- 对角不干净时先查夹具：本例换夹具前连 `floor × floor` 都报 40/30，换过一批 case 才全 0 —— 对角非 0 不等于
  "没有正确答案"，可能是输入量级/饱和把语义差异淹掉了（同链路的饱和探针打到的极值是 `±2.14748365e+09`，
  即 int32 边界）。
- 矩阵只覆盖你列进轴的那两步；矩阵全 0 也不代表整链等价（本条只定位取整，不定位累加顺序、位宽、饱和位置）。
- 列的含义依赖 case 分组固定；两次运行之间若重新生成过 case，**只比较两次都出现且数值不变的列**才有效。
