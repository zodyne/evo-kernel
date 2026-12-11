---
id: cordic-q15-atan-step-round-not-floor
type: lesson
status: validated
scope: global
domain: matlab-porting
tags: [cordic, fixed-point, rounding, q15, matlab, 对拍, fft]
triggers:
  - "复刻 MATLAB 定点 CORDIC 的相位累加 / atan 表步长（表值 ×32768 的 Q15 定点），不确定每步取整是 round 还是 floor/trunc"
  - "本地 CORDIC 模型的 z 序列逐级比真值偏 1（失败信号：-60/-28/-13/-5 而真值是 -59/-28/-12/-4）"
  - "定点链对拍 exact 命中数很低（如 29/248），要判断差在方向判定还是取整语义"
  - "P-code CORDIC 的方向用整数 z 比较符号（z>=0 取 +1），换成浮点 atan 后方向序列与真值不一致（失败信号）"
  - "准备把 math.floor / np.round 当成 MATLAB round 的等价物，直接搬进定点相位路径"
created: 2026-12-02
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23675-5f8d-73b6-b1a4-417a4a9dcfe5
last_verified: 2026-12-02
superseded_by: null
schema_version: 1
related: [fft-butterfly-split-shift-per-stage, shift-round-combo-matrix-locate-rounding, matlab-fixed-fft-int64-accumulator, matlab-pcode-equivalence-via-mat-probe-roundtrip]
---

# CORDIC 相位步长是 `round(atan(2^-i)*32768)`：用 floor 会逐级偏 1，round 版才逐位对上

## 主张

这条 P-code 的 CORDIC 相位累加按

```
d = 1 if z >= 0 else -1;  z -= d * round(atan(2**-i) * 32768)      # i = 1..15
```

推进：atan 表按 2^15 定点化（×32768），**每步对表值取 round**，方向由整数 z 的符号决定。把它搬成 Python 时必须复刻 round——用 `math.floor`（或 trunc）会让 z 每步偏 1，15 步后方向/输出与真值分叉；换成 round 后同批样本逐位相等（exact 210/210、882/882、6000/6000）。

## 为什么

Q15 表值本身已是整数，但 `atan(2^-i)*32768` 才是真语义；floor 把它系统性地压 1 LSB，误差不是噪声而是单向偏置，且逐步累积到符号翻转（-59 → -60 只是第 1 步，后面每次比较 `z>=0` 都可能换向）。所以判别它不能看均值/最大误差，要看**同批 case 里逐位相等的个数**：round 29/248 vs floor 2/248，再往上就是 210/210、882/882 这种全等。

## 证据（切片命令 ↔ 结果，逐字）

- 探针从真值侧拿到的 z 序列（`reference/probes/fft_goal_cordic2_iterations.mat`）：
  `0 900496 0 0 [] 1 900496 0 0 [] 2 900496 450248 -59 [] 3 1013058 225124 -28 [] 4 1041199 98492 -12 [] 5 1047355 33417 -4`
- 本地复现（可见代码：`for i in range(1,16): d=1 if z>=0 else -1; z-=d*round(math.atan(2**-i)*32768); print(i,d,z,round(z/256),math.floor(z/256)...`）：
  `1 1 -15193 -59 -60 2 -1 -7166 -28 -28 3 -1 -3091 -12 -13 4 -1 -1046 -4 -5 5 -1 -22 0 -1 6 -1 490 2 1 ...`
  → 第 3、4 列是 `round(z/256)` 与 `floor(z/256)`：round 列 `-59/-28/-12/-4` 与探针一致，floor 列 `-60/-28/-13/-5` 逐步偏 1。
- 同一批 248 个样本上三选一的 exact 命中数（探针参数 `round 0` 固定，变的是取整写法）：
  `round 0 round mean 6.283 max 27.313 exact 29 / 248 round 0 floor mean 6.646 max 29.833 exact 2 / 248 round 0 trunc mean ...`
- 采用 round 后的逐位对拍：
  `round True exact 210 / 210 max 0.0 mean 0.0 z [(-1, -1), (-1, -1), ...]`；
  `exact 882 882 max 0.0 mean 0.0 bad []`（product 对拍，改前同批只有 `772 / 882` 且 `max 790229138353.8647`）；
  `each exact [6000 6000 6000] all 6000 / 6000 max [0 0 0] bad []`（随机侧三列各自全等）。
- 真值侧的输入量级也就是整数域：`{'x': 256000, 'y': -128000, 'z': 0, 'it': 0, 'a': 219848, 'b': -109924, 'outz': 0, 'error': array([], dtype='<U1')}`。

## 边界 / 反例

- 这条只定「这条 CORDIC 相位表」的取整语义。同项目另一条 DBF 移位+取整链用组合矩阵定出的语义是 **floor**（见 related `shift-round-combo-matrix-locate-rounding`），两条不能互套——整链不存在统一取整规则。
- 切片只比较了 round/floor/trunc 的 exact 命中数，**没有单独构造 .5 tie 样本**验证取整方向；落地前要用 tie 输入确认（不要默认 `np.round` 与 MATLAB round 在 tie 上同行为）。
- 探针 `.m` 源码与 atan 表原文不在切片里；「表值 = round(atan(2^-i)*32768)」是从本地模型命令 + 探针 z 序列逐项吻合（-59/-28/-12/-4）反推出来的，不是读源码所得。
- `exact 210/210`、`882/882`、`6000/6000` 只覆盖已捕获样本；不等于整链逐位等价（同一会话末条仍自述"仍是浮点近似，不是定点 P-code 的逐位实现"）。
