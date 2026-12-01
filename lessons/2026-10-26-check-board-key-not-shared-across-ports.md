---
id: check-board-key-not-shared-across-ports
type: lesson
status: candidate
scope: project:algommw-plus
domain: verification
tags: [algommw, algommw-plus, check-gate, expected-boards, profile, regression-baseline]
triggers:
  - "把 --check 离线回归闸门从 algommw(Python) 移植到 algommw-plus(C++ GUI)，或反向搬"
  - "--check 报『未收录该 profile 的回归基线 / EXPECTED_BOARDS 现有: [...]』（失败信号：误判成链路回归或数据缺失）"
  - "同一块板在两仓的 profile 目录名不同（sr61 vs sr61_tdm、afm761 vs afm761_ddm），要决定喂哪个目录"
  - "给新板登记 --check 基线，不知道三元组从哪来、表项该写什么键"
  - "看到 --check 未收录就准备改算法或查采集数据（失败信号：没先看已登记键列表）"
created: 2026-10-26
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:5e23898a-b259-46ea-9e59-ee22c3401069
last_verified: 2026-10-26
superseded_by: null
schema_version: 1
related: [algommw-viz-check-offline-full-chain, algommw-plus-five-gate-verification, npz-parity-gate-array-count-must-match-artifact-keys, parity-run-must-use-baseline-profile]
---

# 跨实现搬 `--check` 时，板名键不通用：Python 侧是 `sr61`/`afm761`，C++ GUI 侧是 `sr61_tdm`/`afm761_ddm`

## 主张

`algommw` 与 `algommw-plus` 各有一份 `EXPECTED_BOARDS` 回归基线表，表键不通用：Python `main.py --check` 登记的是 `sr61`、`afm761`，C++ GUI `algommw_gui --check` 登记的是 `sr61_tdm`、`afm761_ddm`。**把一侧的 profile 目录名直接喂给另一侧的 `--check`，会在跑处理链之前就报「未收录该 profile 的回归基线」**——这不是链路回归，也不是采集数据缺失，而是表里没有这个键。

报错本身给出了补救：`新增板请先在 --check 下跑通一次取得三元组再入表(见 run_check doc...)`。也就是先用不判基线的跑法得到 `(帧数, 检测点, 航迹点)` 三元组，再按该侧的表键登记。

## 为什么

从两次报错的键名可以看出，`--check` 用 **profile 目录名**（`sr61` / `sr61_tdm`）去查基线表。两仓的 profile 命名在移植时分叉了（C++ 侧区分 TDM/DDM 后缀），于是「同一块物理板」在两侧对应两个不同的键。查表失败发生在链执行之前，所以拿它推断算法退化或数据缺失会南辕北辙。先读报错里的 `EXPECTED_BOARDS 现有: [...]`，就能确认是登记问题还是链路问题。

## 证据（切片命令 ↔ 结果，逐字）

- Python 侧喂 C++ 的 profile 名：
  `$ cd /Users/zodyne/Dev/algommw && python3 python/viz/main.py --check --profile-dir profiles/sr61_tdm --capture-dir ...`
  ↳ `--check 未收录该 profile 的回归基线: sr61_tdm EXPECTED_BOARDS 现有: ['afm761', 'sr61']。新增板请先在 --check 下跑通一次取得三元组再入表(见 run_check doc...`
- C++ GUI 侧喂 Python 的 profile 名：
  `$ cd /Users/zodyne/Dev/algommw-plus && /tmp/algommw-p3-baseline/app/algommw_gui --check --profile-dir /Users/zodyne/Dev/algommw/profiles/sr61 --capture-dir ...`
  ↳ `--check 未收录该 profile 的回归基线: sr61 EXPECTED_BOARDS 现有: [afm761_ddm, sr61_tdm]。新增板请先在 --check 下跑通一次取得三元组再入表(见 run_check doc...`
- 同一会话里 C++ 侧的 G4 门（`tools/check/check.sh`）用 `sr61_tdm` 能正常跑通（表项与 profile 名匹配时正常）：
  `$ tools/check/check.sh ...` ↳ `G4G6=0 G10=0 G7=0   sr61_tdm    G4: OK(1180,27879,2432)  chain=1.954 ms/frame(≤2.5 判) ...`
- 对照：采集目录真的不存在时是另一条报错，不是「未收录基线」：
  `$ ... algommw_gui --check --profile-dir profiles/sr61_tdm --capture-dir /nonexistent ...` ↳ `check_exit=1 capture /nonexistent failed: opendir 失败: /nonexistent ...`

## 边界 / 反例

- 本条只证明「键名不通用」与报错语义；`EXPECTED_BOARDS` 的具体实现（键是否 100% 取目录 basename、是否还有别名）本次没有读源码，报错文本已足够支撑判据。
- 若哪天真把旧 profile 名登记进新表，键就能对上——但**参数是否等价是另一回事**，见 `parity-run-must-use-baseline-profile`：能跑 `--check` 不等于和旧基线可比。
- 不要把「未收录」当成「采集数据坏」：后者报 `capture ... failed: opendir 失败`，两条信息不同。
