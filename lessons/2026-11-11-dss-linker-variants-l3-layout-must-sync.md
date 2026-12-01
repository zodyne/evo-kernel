---
id: dss-linker-variants-l3-layout-must-sync
type: lesson
status: candidate
scope: project:afm761-dev
domain: embedded-build
tags: [linker-script, dss, l3, memory-map, ti-mmwave, build-variants]
triggers:
  - "改 awr2e44p/DSS 的 L3 内存布局、新增 `.bss.dss_l3` 或 REUSABLE 段"
  - "仓库里同一核有多份 linker cmd（默认 / _enet / _cm4 变体）"
  - "只改了一份 linker 脚本就准备宣布『内存布局改好了』（失败信号）"
  - "固件链接 exit=0，但没读过生成的 .map 里段的 ORIGIN/LENGTH"
  - "两份 linker 脚本的 DSS_L3 起点或保留区写法不一致（失败信号：diff 出现整段差异）"
created: 2026-11-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:d756f352-d728-4169-832a-a38a877e91f5
last_verified: 2026-11-11
superseded_by: null
schema_version: 1
related: [default-config-pass-does-not-cover-variants]
---

# 同一 DSS 核的多份 linker cmd 各写一套 L3 布局：改一份 ≠ 改好了

**主张**：afm761-dev/awr2e44p-main 里同一颗 DSS 至少有三种链接脚本消费同一段 L3：`dss/mmw_dss_linker.cmd`、`dss/mmw_dss_linker_enet.cmd`、`dss_cm4/mmw_dss_cm4_linker.cmd`，且 L3 的起点/保留区写法并不一致。改内存布局时必须逐份 diff 落同一套数值，重建后从 `.map` 里读实际 ORIGIN/LENGTH；只看「链接成功」不算验收。

**为什么**：链接脚本不是被公共 include 的头文件，每份是一张独立内存图；构建哪个变体、用哪份脚本由构建配置决定，漏改一份不会报错——链接照样 exit 0，只是段落在别的地址（或落进别核保留区）。能证明实际落点的只有 `.map`：它按 region 打印 origin / length / used / free，能直接看出新段进了哪块。

**证据（切片命令 ↔ 结果）**：
- 两份 DSS 脚本的 L3 段确实不同：`diff <(sed -n 36,60p dss/mmw_dss_linker.cmd) <(sed -n 36,60p dss/mmw_dss_linker_enet.cmd)` → `7,11c7,9`，默认脚本一侧含 `/* 前 800 KiB DSS L3 保留给 MSS，C66 如需 L3 只能从 0x880C8000 之后放置。 */` 与 `DSS_L3: ORIGIN = 0x880C8000, LENGTH…`（切片截断在 LENGTH 前）。
- enet 变体是另一套写法：`grep -n "RESERVED\|dss_l3" dss/mmw_dss_linker_enet.cmd; python3 …` → `44: DSS_L3_RESERVED: ORIGIN = 0x882CC800, LENGTH = 0x33800`、`76: .bss.dss_l3 {} > DSS_L3`，脚本自己输出 `enet patched exit=0`。
- 第三份（CM4 变体）用追加语法复用 L3：`grep -rn "REUSABLE\|882[dDeEfF]" --include="*.cmd" …` → `dss_cm4/mmw_dss_cm4_linker.cmd:13: .text.pow: {} >> DSS_L3_REUSABLE`、`14: .text.sin: …`（`>>` 而不是 `>`）。
- 改完读实际落点：`for m in *dssDDM.map *cm4DDM…` → `== awr2x44P_mmw_demo_dssDDM.map 14: DSS_L2 00800000 00040000 00035df9 0000a207 RWIX 17: DSS_L3_CCM…`（origin 0x00800000 / length 0x00040000 / used 0x00035df9 / free 0x0000a207）。
- 佐证「链接成功不等于布局对」：第一次固件构建 `exit=0`（`[C66 Device/Type: awr2x44P/awr2x44P] Building file: dss/dssgenerated/ti_dpl_config.c …`）发生在 linker 脚本改动之前；第二次构建产物在 `fwbuild2/` 下才被用来读 `.map`。

**边界 / 反例**：
- 切片没有保留 patch 的具体前后文本，也没显示某个变体真的踩进 MSS 保留区的实测后果（上板/踩内存）；本条只证明「多份脚本布局确实不同」+「改完必须逐份同步并用 .map 核对」，不把某次故障归因给它。
- `DSS_L3_RESERVED` 在 enet 脚本里保留给谁、保留区为什么是 `0x882CC800 + 0x33800`，切片没写全；引用具体地址前回读两份脚本原文。
- 只适用于「一核一份 linker cmd、按构建变体切换」的 TI 多核工程；单脚本工程没有这个面。
- `.map` 里的 used/free 是链接期静态占用，不等于运行时峰值；本条只把它当「段落落点」证据。

**失败信号**：
- 只 `grep` 了默认 `mmw_dss_linker.cmd` 就回答「L3 从 0x880C8000 开始」。
- 改了 L3 的 ORIGIN/LENGTH 后，验收记录里没有 `.map` 的段落读数。
- 另一份 `*_enet.cmd` / `*_cm4.cmd` 的 diff 里仍留着旧的保留区数值。
