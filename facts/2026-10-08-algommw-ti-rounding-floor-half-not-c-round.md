---
id: algommw-ti-rounding-floor-half-not-c-round
type: fact
status: validated
scope: project:algommw-plus
domain: signal-processing
tags: [algommw, ti, rounding, floor, round, track, porting]
triggers:
  - "审阅/重写 algommw(-plus) 的航迹 unit 解缠或 UnrollVel 路径，想把 floor(x+0.5) 改成 round()/lround()（失败信号）"
  - "复刻 TI C6000 参考实现里的取整/别名选择，负半整数附近结果与 TI 差一个别名间隔"
  - "C→C++17 移植后逐位对拍只在负半整数样本上失败，源码公式看起来等价（失败信号）"
  - "给速度别名解缠选取整写法，纠结用 round() 还是 floor(x+0.5)"
  - "看到 floor(x+0.5) 被当成冗余写法、准备顺手简化（失败信号）"
created: 2026-10-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3dd-8c25-7475-af70-367f07d331f3
last_verified: 2026-10-08
superseded_by: null
schema_version: 1
related: [mmw-cpp17-port-golden-equivalence, fma-contraction-invalidates-bitwise-acceptance-gates]
---

# algommw 复刻 TI 的取整语义：保留 `floor(x+0.5)`，不能用 C 的 `round()`

**主张**：algommw(-plus) 的航迹速度别名解缠路径里，把值取到最近整数的写法是 `floor(x + 0.5)`（半整数向上取整），**不能**替换成 C99 的 `round()`（半整数远离零取整）——两者在负半整数上结果差 1，落在别名公式上就是差一个别名间隔。

**为什么**：`round()` 对 -0.5、-1.5… 按"远离零"取整（-0.5→-1），而 `floor(x+0.5)` 在负半整数上向上取（-0.5→0、-1.5→-1），后者才是 TI 参考实现的语义。该路径用取整结果挑选"与 exp 最接近的别名"（`out = in + 2·v_max·floor( (v_max + (exp − in)) / (2·v_max) )`），所以取整差 1 会让 out 差 `2·v_max`（一个别名间隔）。正输入上两种取整完全相同，问题只暴露在负速度/负距离变化率一侧。

**证据（切片命令 ↔ 结果，逐字）**：

- `grep -n "UnrollVel\|xTrackUnitUnroll\|floor\|round" core/src/dpu/track/unit.c` →
  `429: * TI 写成 floor 形式,与"取使 |out−exp| 最小的那个别名"等价:`
  `430: *     out = in + 2·v_max·floor( (v_max + (exp − in)) / (2·v_max) )`
- 同文件的显式警告（另一条 grep 的命中）：`core/src/dpu/track/unit.c:432: * 用 floor(x+0.5) 而不是 C 的 round():后者是"远离零取整",负半整数上与 TI 不一致。`
- `core/src/dpu/track/unit.h:9` 同样命中这句取整说明的关键词（切片未展示该行全文）。

**反例 / 边界**：

- 差异只出现在负半整数（tie）上；输入保证非负时 `round()` 与 `floor(x+0.5)` 同值，但本路径的 `exp`/`in` 可正可负，不能据此放宽。
- 换 `lround()`/`llround()` 同样按远离零取整，不能因为"返回整型"就当作等价替换。
- 本条记录的是 algommw 复刻 TI 时的取舍（源码注释自述），不是"`round()` 有 bug"；C 标准语义下 `round()` 行为本身是正确的。
- 本会话只核到注释与公式本身，未在切片里跑负半整数的数值探针；引用本条时以源码调用点为准。

**失败信号（未来命中即该想起本条）**：

- 负速度/负距离变化率目标的解缠值与 TI 参考/旧实现差一个固定别名间隔（`2·v_max`），而正速度目标全部对上。
- 逐位对拍只在负半整数样本上失败，源码 diff 却只是 `floor(x+0.5)` → `round()`/`lround()` 这类"等价简化"。
- review 意见把 `floor(x+0.5)` 标为"可以简化成 round()"。
