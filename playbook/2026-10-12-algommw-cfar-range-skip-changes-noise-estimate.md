---
id: algommw-cfar-range-skip-changes-noise-estimate
type: lesson
status: validated
scope: project:algommw
domain: radar-dsp
tags: [algommw, cfar, skip, fov, noise-estimate, xnoise]
triggers:
  - "改 CFAR 的 range skip（跳过靠前的若干 range bin 再估噪声），想只按检出数增减解释结果（失败信号）"
  - "对拍两次不同 skip 的 CFAR 输出，发现共同区域的点数和 xNoise 也变了（失败信号）"
  - "调 FOV/min_range 之后点数变了，想判断是纯输出裁剪还是判决变了"
  - "把 CFAR 参数扫描的检出数变化全归因到『裁掉了那部分区域』"
  - "审查/移植 algommw 的 CFAR 噪声估计路径，想知道 skip 作用在估计还是输出"
created: 2026-10-12
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a1170f-46e1-737d-982c-a577248a1935
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [ti-sdk36-manual-cfar-order-is-doppler-first, algommw-cfar-doppler-window-is-circular]
---

# CFAR 的 range skip 会改噪声估计，不是纯输出裁剪——只有 FOV 是纯裁剪

## 主张

algommw 的 CFAR 里，**range 维 skip 参与噪声底估计**：调大 skip 不仅会砍掉被跳过区域的点，还会改变"共同区域"里那些点的 `xNoise` 与门限，从而改变判决本身。对照地，**FOV 只是裁剪输出**，不改噪声估计。可用一条可证伪的区分来钉死二者：对拍 skip=0 与 skip=60 两次输出，看两次都检出的那批点的 `xNoise` 是否逐点相同。

## 为什么

如果 skip 只作用在输出上，两次运行的共同检出点应当是同一批、`xNoise` 逐点相同，只是少了被裁区域。实测共同点里有相当比例的 `xNoise` 发生变化，说明 skip 已经进了噪声底的计算窗口——所以"skip 前后的检测统计差"不能当成一次纯裁剪来解释。

## 证据（会话切片，命令 ↔ 结果）

- 探针 `04_cfar_knobs.py` 的 ⑤ 段标题即判据：「一个可证伪的区分：FOV 只是裁剪输出，skip 会改噪声估计」。
- 实测（sr61，一次性对照脚本）：`skip=0 检出 459，skip=60 检出 275，共同点 275 共同点里 xNoise 不同的个数 = 19`。
- 同段实验被改写加固（NSAMP 从 12 提到 20）后回显仍以该判据开头：「已替换 ⑤ 段，NSAMP=20  ⑤ 一个可证伪的区分：FOV 只是裁剪输出，skip 会改噪声估计」；随后 sr61/afm761 两块板都跑通（`sr61 OK afm761 OK`）。
- 探针脚本对 `rd_map`/CFAR 的调用经 `binding`（`sys.path` 指向 `algommw/python`），参数直接取自 `profiles/*/profile.toml` 的 `[cfar]` 段。

## 边界 / 反例

- 459 / 275 / 19 三个数字来自会话里的一次性对照脚本（同批帧、同板 sr61），不是改写后 ⑤ 段的最终印刷输出；方向与 ⑤ 段判据一致，但要用最终探针复跑一遍再引用精确值。
- `xNoise` 是 CFAR 输出里的噪声/门限相关字段，本次未逐行核对其公式；也未取证 skip 在 `prvRangeNoise` 循环边界（`ulRangeLo/ulRangeHi`）里的具体作用公式。
- 本条只说 range 维 skip 与 FOV 的区别；doppler 维的窗是环形的（见 `algommw-cfar-doppler-window-is-circular`），不要混用边界模型。
