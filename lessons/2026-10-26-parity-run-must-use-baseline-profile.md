---
id: parity-run-must-use-baseline-profile
type: lesson
status: candidate
scope: project:algommw-plus
domain: verification
tags: [algommw, algommw-plus, g5, npz, parity, profile, baseline, array-equal]
triggers:
  - "做移植后的 G5/npz 逐数组对拍，准备直接用新仓的 sr61_tdm / afm761_ddm profile"
  - "对拍出现计数差几百（如检测点 38590 vs 27879、航迹点 2638 vs 2432），怀疑代码不等价（失败信号：没核对两次运行加载的 profile）"
  - "新旧仓同一块板的 profile 名不同（sr61 vs sr61_tdm），要选一份配置生成对比产物"
  - "要复现旧仓 --check 输出的『回归基线 ✓』三元组"
  - "旧 profile 在 --check 下报未收录，想改用落盘 npz + 外部脚本对比"
created: 2026-10-26
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:5e23898a-b259-46ea-9e59-ee22c3401069
last_verified: 2026-10-26
superseded_by: null
schema_version: 1
related: [algommw-viz-check-offline-full-chain, npz-parity-gate-array-count-must-match-artifact-keys, check-board-key-not-shared-across-ports, algommw-profile-single-config-source, bytes-exact-oracle-gate-for-pipeline-port]
---

# G5/npz 逐数组对拍：新实现必须加载产生基线的那份 profile，不能用新仓改名后的 profile

## 主张

做 G5/npz 逐数组对拍时，可比性的前提是**两次运行加载同一份 profile**。本会话里，旧基线 `/tmp/g5/old_sr61.npz` 由旧仓 `algommw` 的 `profiles/sr61` 产生（`帧 1180 · 检测点 38590 · ours 航迹点 2638(回归基线 ✓)`）；要让新 C++ 实现复现它，必须让它也加载**旧仓的 `.../algommw/profiles/sr61`**（产物 `/tmp/g5/new_sr61_oldcfg.npz`），而不是新仓的 `profiles/sr61_tdm`。

同一块 sr61 板，新仓 `sr61_tdm` 的 G4 门期望三元组是 `(1180,27879,2432)`，与旧仓当前基线 `(1180,38590,2638)` 相差 1 万+ 检测点、200 条航迹。直接用新 profile 对拍，会把**配置漂移**误判成**代码不等价**；换回旧 profile 落盘后，`npz_compare.py` 报 `sr61_g5=0 ... equal=True`。

## 为什么

G5 的判据是「同一输入、同一配置下输出数组逐元素相等」。profile 是链路的第一性输入（CFAR/波形/截断等参数都在里面），两侧 profile 只要有一项不同，检测数、航迹数就会系统性偏移，逐数组相等必然失败。此时失败信号长得像代码 bug（点数差几百/上千），但根因在输入配置，不在实现。先固定 profile 来源，再谈逐位/逐数组对拍，才能把变量隔离到代码。

## 证据（切片命令 ↔ 结果，逐字）

- 旧基线的来源与三元组：
  `$ cd /Users/zodyne/Dev/algommw && python3 python/viz/main.py --check --profile-dir profiles/sr61 --capture-dir ...`
  ↳ `载入 profile: profiles/sr61 结果已落盘: /tmp/g5/old_sr61.npz 帧 1180 · 检测点 38590 · ours 航迹点 2638(回归基线 ✓) exit=0`
- 新实现用旧 profile 落盘（后台任务 `b3g176rs2`）：
  `$ tail -3 /private/tmp/claude-501/.../tasks/b3g176rs2.output` ↳ `wrote /tmp/g5/new_sr61_oldcfg.npz (1180 frames)  [exited with code 0]`
- 新旧产物逐键对比（同 profile 后）：
  同一批对拍输出 ↳ `frames (1180,) (1180,) True` / `det_frame (38590,) (38...`
- 汇总对拍通过：
  `$ python3 -I tools/check/npz_compare.py /tmp/g5/old_sr61.npz /tmp/g5/new_sr...`
  ↳ `sr61_g5=0 afm_g5=0  track_vr old=(2638,)/float32 new=(2638,)/float32 equal=True  track_spd old=(2638,)/float32 new=...`
- 同一块板在新仓 `sr61_tdm` 下的门期望（与旧基线不同的三元组）：
  `$ tools/check/check.sh ...` ↳ `G4G6=0 G10=0 G7=0   sr61_tdm    G4: OK(1180,27879,2432)  chain=1.954 ms/frame(≤2.5 判) ...`
- 旁证：旧仓 `check.py` 里记着 profile 参数改过（`2026-10-10 因 [cfar.range] guard_len 4→8 ...`），说明「同名板」的配置会随仓库演进漂移，不能假定两仓等价。

## 边界 / 反例

- 本条只针对「复现旧基线」的对拍。如果本轮目的就是验证新配置，计数变化是预期结果，应改用「相对基线的预期增量/容差」作判据，不能强求 `np.array_equal`。
- 证据里的 `equal=True` 是 `/tmp/g5/old_sr61.npz` 与 `/tmp/g5/new_sr61_oldcfg.npz` 这一对产物；基线若重新生成（新采集/新 HEAD），要重新确认它对应的 profile，不能照抄本次路径。
- 两仓 profile 目录名不同（`sr61` vs `sr61_tdm`）还会触发另一条独立问题：新仓 `--check` 的 `EXPECTED_BOARDS` 不认旧仓板名，见 `check-board-key-not-shared-across-ports`；本会话最终走的是「旧 profile 落盘 npz + 外部 `npz_compare.py` 对比」，而不是让 `--check` 接受旧板名。
- 对拍前还要确认两边 `--capture-dir` 指向同一份采集；本条只隔离了 profile 变量，没有替代采集一致性检查。
