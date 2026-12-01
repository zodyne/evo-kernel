---
id: npz-parity-gate-array-count-must-match-artifact-keys
type: lesson
status: candidate
scope: global
domain: verification
tags: [npz, parity-gate, schema-drift, array_equal, 对拍]
triggers:
  - "写/审 npz 落盘对拍闸门，判据是『N 个数组 np.array_equal 全真』"
  - "闸门声明的数组数（如 8）与基线产物 np.load 出的 key 数（如 6）不一致（失败信号）"
  - "把对拍闸门从旧实现搬到新实现，基线产物是上一代落盘格式"
  - "准备把文档里的『8 数组全真』当可执行验收清单去跑"
  - "审计落盘 schema 漂移类断言（新旧实现 savez 的 key 集合不同）"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3cc-9395-7184-a4b7-4bc91262d090
last_verified: 2026-10-09
superseded_by: null
schema_version: 1
related: [count-only-acceptance-gates-miss-value-drift, ctypes-mirror-offsetof-full-compare, doc-number-reverify-after-clean-rebuild]
---

# npz 对拍闸门的数组清单，先与基线产物的实际 key 集合对平

**主张**：文档/闸门写「N 个数组 `np.array_equal` 全真」时，N 不能是照抄来的声明——先对基线产物（`data/results/*.npz` 这类）跑一次 `np.load(...)` 枚举实际 key，把两侧数量对平，再谈闸门怎么构造。本次实测：PLAN.md:502 的 G5 声明 **8 个数组** `np.array_equal`，而 legacy 基线 `data/results/*.npz` 的实测 key 数是 **6**。数字对不上时，「8 数组全真」无法按字面构造；必须先说清差额来自哪条落盘路径（新实现新增字段，还是另一个 saver 产物），而不是直接照清单开写。

**为什么**：`np.array_equal` 的清单就是「比对集合」的定义。集合大小两侧不一致时，结论可信度完全取决于差额怎么解释：若多出的 key 在基线里不存在，闸门要么取不到 key，要么只能比交集——而「全真」二字会让读者以为覆盖的是全量。枚举 key 集合是零成本动作（读一个产物即可），却是这条判据成立的前提。

**证据（切片命令 ↔ 结果，逐字）**：
- 闸门声明：`$ cd /Users/zodyne/Dev/algommw-plus && grep -n "npz\|落盘\|Save\|save\|--save" PLAN.md` ↳ `502:| G5 | npz 落盘对拍 | 8 个数组 np.array_equal 全真 | 不变 |`
- 基线产物实测：`$ cd /Users/zodyne/Dev/algommw && python3 -c "... for p in sorted(glob.glob('data/results/*.npz')): with np.load(p) as z: ..."` ↳ `20260430楼下行走_20260910_082011.npz frames= 700 keys= 6    max_det/frame= 36 mean= 24.7 nonzero_frames= 700    max_tracks= …`；同目录另一次汇总扫描 ↳ `20260430楼下行走_20260910_082011.npz ndet= 17321 ntracks= 883 20Km_h_20260914_111349.npz ndet= 19547 ntracks= 1611 …`
- 这些 npz 的写出口（证明基线格式由谁定义）：`$ grep -n "class SaveWorker\|def _save\|savez\|frames=\|track_vr\|track_spd\|np.savez" python/radar_viz/pipeline.py` ↳ `382:class SaveWorker:` / `455:        np.savez_compressed(`

**边界 / 反例**：
- 「8 个数组」可能指**新实现**要落的 schema（比 legacy 多两个字段）。本条不是判哪边错，而是要求先声明对拍的是哪两代 schema、差集怎么处理；切片只读到单个文件的 `keys=6` 与截断的 key 名，不据此断言具体缺/多哪两个 key。
- 若闸门写成「遍历产物 key 取交集」，N 与产物不一致不会报错，但会静默缩小比对集合——此时必须把实际比对集合的大小写进结论（同因见 `ctypes-mirror-offsetof-full-compare` 的「两侧字段数先对齐再看 mismatches: 0」）。
- 既有产物可能是旧一轮运行遗留：枚举 key 之前先确认这些 npz 就是该闸门要对的那批基线（mtime/命名，见 related 的 `doc-number-reverify-after-clean-rebuild`）。

**失败信号（未来命中即该想起本条）**：
- 照着「N 个数组全真」写闸门或写审计结论，却从没 `np.load` 过基线产物看 key 数。
- 对拍输出报 `mismatches: 0`，但比对集合比声明的清单短。
- 新实现落盘 schema 改了 key，旧闸门的数组清单被原样照搬。
