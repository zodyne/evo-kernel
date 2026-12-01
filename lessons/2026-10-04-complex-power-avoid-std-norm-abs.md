---
id: complex-power-avoid-std-norm-abs
type: lesson
status: candidate
scope: global
domain: dsp
tags: [cpp, complex, norm, libm, dsp, 反汇编]
triggers:
  - "DSP 热循环里用 std::norm / std::abs 算复数功率或幅度"
  - "源码看起来只是乘加，产物 nm/反汇编里却出现 cabsf / _hypotf（失败信号）"
  - "移植到 GCC 5.2/7.3 或 libc++ 后多出 libm 调用"
  - "要证明一段数学代码零库调用，需要选可验证的写法"
created: 2026-10-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:9edc5135-0c41-4d5f-8a58-26d6ec7174de
last_verified: 2026-10-04
superseded_by: null
schema_version: 1
related: [libm-call-audit-via-artifact-symbols]
---

# 求复数功率不要用 std::norm/std::abs：手写 re*re+im*im 才是零库调用

## 主张

求复数功率用 `re*re + im*im`（norm2），不要用 `std::norm`/`std::abs`：GCC 5.2/7.3 的 libstdc++ 两者都落到 `cabsf`，libc++ 的 `std::abs` 落到 `_hypotf`（都含开方）；手写式在三个工具链的 -O2 产物里都是零调用。

## 为什么

`std::norm` 的语义是 |z|²，但实现可能先算 |z| 再平方（读 libstdc++ 5/7 头文件确认），代价是一次 sqrt。热循环里每个单元多一次 libm 调用既慢、符号又随实现变化，无法在跨工具链的审计里稳定断言「无库调用」。手写展开则与平台无关。

## 证据（切片命令 ↔ 结果）

- `calls.awk` 扫 -O2 产物的调用目标：
  - `M apple clang17 libc++  p_norm:[ ]  p_abs2:[ _hypotf ]  p_hand:[ ]`
  - `A -fno-ipa-icf  p_norm:[ cabsf ]  p_abs2:[ cabsf ]  p_hand:[ ]`
  - `B -fno-ipa-icf  p_norm:[ cabsf ]  p_abs2:[ cabsf ]  p_hand:[ ]`
  - 其中 `p_norm` 用 `std::norm`、`p_abs2` 用 `std::abs`、`p_hand` 是手写式。
- 结论写入 `docs/02-cpp17-for-dsp.md` §3.2「求功率：不要用 `std::norm` 或 `std::abs`」。

## 边界

- Apple libc++ 的 `std::norm` 会被内联成乘加（无调用），但 `std::abs` 仍调 `_hypotf`；不能按平台赌实现。
- 同类问题：`std::complex` 乘法在部分工具链会调 `__mulsc3`（docs/02 §3.1），内核里同样建议手写 `cmul`。
- 审计手段本身有盲区：`nm -u` 看不到内联/硬件指令（见 related）。
