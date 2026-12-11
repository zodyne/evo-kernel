---
id: bfp-mantissa-quantize-signed-saturate
type: lesson
status: validated
scope: global
domain: matlab-porting
tags: [bfp, fixed-point, quantization, saturation, sign, matlab-port, bit-exact]
triggers:
  - "复刻 BFP（块浮点）打包器，块头字段全对、整块字节却处处不等（失败信号：hdr diffs 0 而 block diffs > 0）"
  - "Python 侧按 numpy dtype 直接 astype/截断算尾数，与 MATLAB 打包结果对不上"
  - "定点量化要决定溢出时回绕还是饱和，且下游是位串打包（一个值错位后面全错）"
  - "移植的压缩/打包函数只在 float 输入上验过，没测过超范围样本"
created: 2026-12-04
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:01a23c3b-a19f-73b6-b1a4-418fb083d764
last_verified: 2026-12-04
superseded_by: null
schema_version: 1
related: [adc-wraparound-silent-unlike-saturation-clip, numpy-int-dtype-wraps-with-runtime-warning-only, matlab-oracle-error-pivot-to-saved-capture]
---

# BFP 尾数量化要按块位宽做有符号饱和（保号），不能靠 numpy dtype 截断/回绕

## 主张

复刻 MATLAB 的 BFP 打包器时，尾数那一步必须是**有符号饱和量化**：按该 block 的尾数位宽把值压到
有符号可表示范围（溢出钳到端点）并**保持符号**，而不是让 numpy 按目标 dtype 直接 `astype` 截断/回绕。
本次 Python 编码器做到与已存 block 逐字节相同，靠的就是「有符号饱和量化 + 保号」这一处语义对齐
（同一条自述里的另一处是块 LFSR 的推进顺序，见"边界"，本条不合并）。

## 为什么

BFP 是**块共享指数 + 定宽尾数**，随后按位串打包。尾数一旦被回绕而不是钳位，
① 该值从满量程正数翻成负数（符号丢），② 它的位型与相邻样本的位挤在同一条 bit 流里，
一个元素的位型错会让**整块后续字节全部错位**。所以症状是"块头字段全对、payload 处处不等"，
而不是"个别点不同"——这类差异指数计数/头字段 diff 永远抓不到，只能靠逐字节比。

## 证据（切片命令 ↔ 结果）

- 差异只落在 payload、不在头部：
  `$ PYTHONDONTWRITEBYTECODE=1 python3 -B /tmp/maw_bfp_enc_verify.py`
  → `compression_goal2_capture.mat {'records': 8, 'full prototype block diffs': 6, 'prototype hdr diffs': 0, 'prototype mant…`
  （`hdr diffs: 0` + `block diffs: 6` ⇒ 位宽/头部解析已对，问题在尾数那一段）
- 末条 assistant 原文（**自述，非命令输出**）：*"The BFP `reshape=0` encoder matches 46/46 saved blocks
  byte-for-byte with two changes: use signed quantization with saturation and sign preservation, and
  advance the block LFSR in range-major order"*。
  该 `46/46` 计数在切片命令输出中**没有出现**，切片最后一次 `maw_bfp_enc_verify.py` 打印仍是
  `full prototype block diffs: 6`（且"prototype blocks"与"saved blocks"是两个口径，无法据此判定矛盾）。

## 边界 / 未验证

- 本条 `verified_by: human`：结论来自会话末条自述，**没有**切片命令级别的对照实验
  （例如"同一份实现去掉饱和后 block diffs 变多"）。要升到 command 需做一次消融：
  只把饱和换回截断、重跑同一 `enc_verify`，看 diffs 是否上升。
- 饱和边界的取值（对称 `±(2^(w-1)-1)` 还是不对称 `-2^(w-1)`，以及 clamp 前是否先四舍五入）
  切片未记录；这两点会各差 1 LSB，同样是"看似全对、逐字节不等"的来源。
- 同一条自述的第二处改动——**块 LFSR 按 range-major 推进**——本条不含该主张；
  只改量化不改位序仍然对不上，落地时要一起看。切片里能看到的只有位序序列打印
  （`32,48,56,60,62,63,31,47,23,43,21,42,53,…`）与逐块 traversal 痕迹，不足以单独成条。
- 适用范围是"打包后按位串落盘/比字节"的编码器；若下游只比数值（不打包），回绕与饱和的差异
  会退化成个别元素误差，处置方式不同（见 `adc-wraparound-silent-unlike-saturation-clip`）。

## 失败信号（未来命中即该想起本条）

- 对拍结果里 `hdr/头字段 diff = 0` 但整块字节不等，却在查指数或位宽计算。
- 移植实现对超范围样本用 `astype`/取低位，且只在正常幅度输入上验过。
