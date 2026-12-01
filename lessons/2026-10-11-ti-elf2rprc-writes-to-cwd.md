---
id: ti-elf2rprc-writes-to-cwd
type: lesson
status: candidate
scope: global
domain: build-system
tags: [ti, mmwave, elf2rprc, multicoreImageGen, appimage, cwd]
triggers:
  - "调用 TI elf2rprc.js 把 .xer5f/.xe66 转 .rprc，命令 exit=0 但目标目录里找不到 .rprc（失败信号）"
  - "后续 multicoreImageGen 报 File .../xxx.rprc 不存在 / appimage 目标失败"
  - "容器里跑 TI 构建，node 脚本的工作目录与期望的输出目录不一致"
  - "排查 elf2rprc 的『产物去哪了』——全盘 find 才在别处找到同名 .rprc"
created: 2026-10-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:d38c7bfb-ed0e-4021-88aa-3776207f28b4
last_verified: 2026-10-11
superseded_by: null
schema_version: 1
---

# TI elf2rprc.js 把 .rprc 写在进程 CWD，不跟随期望输出目录

**主张**：TI 的 `elf2rprc.js` 生成 `<basename>.rprc` 到**运行进程的当前工作目录**；CWD 不对时命令 exit=0、目标目录却空空如也，产物出现在别处，下游 `multicoreImageGen` 按预期路径找 .rprc 就报 `File ... not found`、appimage 目标失败。调用前要先把工作目录固定到期望的输出目录（`cd` 或容器 `-w`），调用后要核对 .rprc 的实际落点。

**为什么**：exit=0 会被当成功信号；不核对落点，问题会推迟到下游打包步骤才以「文件不存在」暴露，排查方向容易被误导到 multicoreImageGen 本身。

**证据（本会话命令 ↔ 结果逐字）**：
- 直接跑：`=== 直接跑 elf2rprc.js === exit=0 === 目录里出现了什么 === (无 rprc) === 找找全盘 === /src/awr2x44P_mmw_demo_mssDDM.rprc /src/build/appi...`（期望目录没有，全盘搜索在容器工作目录 `/src` 下找到）。
- 下游失败：`exit=2 [100%] AFM761: multicoreImageGen → awr2x44P_mmw_demoDDM.appimage File /src/build/artifacts/awr2x44P_mmw_demo_mssD...`。
- 清理后重建：`rm -f awr2x44P_mmw_demo_mssDDM.rprc && rm -rf build/appimage && cmake --build build` ↳ `exit=0 ... AFM761: elf2rprc → MSS ... AFM761: multicoreImageGen → awr2x44P_mmw_demoDDM.appimage ...`。

**边界 / 反例**：
- 本条只覆盖「输出落点由 CWD 决定」这一行为；修法可以是 `cd <输出目录> && node elf2rprc.js ...`，也可以在容器上用 `-w` 指定工作目录。
- 别处残留的 .rprc（如仓库根同名文件）要清掉，避免下一步误用旧产物或缓存判断。
