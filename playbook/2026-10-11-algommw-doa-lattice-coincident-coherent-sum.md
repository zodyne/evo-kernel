---
id: algommw-doa-lattice-coincident-coherent-sum
type: lesson
status: validated
scope: project:algommw
domain: radar-doa
tags: [algommw, doa, beamforming, 摆格, 2d-fft, 相干叠加, 重位]
triggers:
  - "算法链 2D 角度 FFT 快路径的谱面与参考实现对不上、或稀疏/非均匀阵列测角增益比预期低"
  - "审查/修改 core/src/dpu/doa/beam.c 的 xGrid 摆格路径（lround(xPosZ)/lround(xPosX) 落格）"
  - "两个虚拟阵元取整后落进同一格点（重位）时，格点值该覆盖还是累加"
  - "给摆格/波束形成补回归测试，需要一条能区分『覆盖』与『相干叠加』的判据"
  - "回归用例在旧（覆盖）实现上也全绿（失败信号：断言粒度不够，没比到完整谱面）"
created: 2026-10-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:4da3e621-ec15-4a02-a2a2-a6a830a9a270
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [algommw-lattice-placeable-no-dedup-check, algommw-doa-beam-1d2d-auto-split, regression-test-red-on-unfixed-code]
---

# 2D 摆格遇重位阵元要相干叠加，不能后写覆盖

**主张**：algommw 的 2D 摆格（`beam.c` 把每个虚拟天线按 `xGrid[lround(xPosZ)][lround(xPosX)]` 放进角度网格）在**两个阵元取整后落进同一格**时，格的复值必须是所有落格阵元贡献的**相干叠加（累加）**，而不是后写覆盖。覆盖会静默丢掉先落格阵元的贡献，丢哪个还取决于循环顺序、不返回任何错误码；相干叠加才是同一物理位置多个虚拟阵元对同一导向矢量贡献之和的正确语义。

**为什么**：摆格路径在 `memset` 清零后逐格写入（切片 `sed -n '270,282p' core/src/dpu/doa/beam.c` 可见「其余补零」+ memset 的实现），写成 `=` 时重复只覆盖不报错，谱面差异只在角度网格值上体现，端到端可能只表现为某个角度的增益偏低——很难从下游现象反推。

**证据**（本会话命令 ↔ 结果逐字）：
- 审计命中：`=== audit #3: beam.c 摆格覆盖 vs 叠加 ===`，`sed -n '270,282p' core/src/dpu/doa/beam.c` 输出摆格循环与 memset 清零。
- 修复前反向对照无判别力：`=== 反向对照(= 覆盖版本,应失败) === test_doa_scan: all passed 退出码: 0`（旧实现也全绿，说明最初用例只比了粗粒度输出）。
- 改用整张谱面逐位比较后判别力成立：`=== 反向对照(= 覆盖版,应 assert 失败) === Assertion failed: (memcmp( axSpecA, axSpecB, sizeof`；`=== += 版本(应通过) === test_doa_scan: all passed 退出码: 0`。
- 落地提交：`3b8c120 fix(doa): 2D 摆格对重位阵元改为相干叠加,补谱面逐位的…`（`git log --oneline 434ef3f..HEAD`）。

**边界 / 反例**：
- 若某个 profile 的几何表保证阵元永不重位，这条路径不触发；但「不重位」判据在 `bDoaLatticePlaceable` 层并未实现（见 related），不能把「上游保证不重位」当免修理由。
- 证据只覆盖 2D 角度 FFT 快路径（`beam.c`）的重位情形；1D 路径与 dml/music 等估角后端是否共用同一摆格代码，本切片未验证。
- 反向对照的意义只在「旧行为也通过 ⇒ 断言口径不够」这一步；改坏代码后用例依然通过时，先怀疑断言粒度（比整张谱面/逐位），而不是先否定结论本身。
