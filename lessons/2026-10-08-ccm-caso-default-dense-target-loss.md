---
id: ccm-caso-default-dense-target-loss
type: lesson
status: candidate
scope: project:ccm_sim
domain: radar-simulation
tags: [ccm, cfar, caso, os-cfar, dense-target, detection, afm761]
triggers:
  - "把 ccm_sim 检测链路同步成纯 DDM 参考实现（afm761_modular）的 CASO-CFAR 默认值之后"
  - "密集组（60–70 m、间距 0.4 m）检出从 ~21/26 掉到 ~4/26（失败信号）"
  - "要在 ccm_sim 里把 cfar 切到 OS 模式 / 调 os_rank_ratio"
  - "检测总数从 ~1400 掉到 ~540，但孤立目标还在，想判断是算法退化还是参数口径"
created: 2026-10-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:f2f8911a-7432-4ac8-a0bc-e679b1d7e919
last_verified: 2026-10-08
superseded_by: null
schema_version: 1
related: [upstream-caliber-migration-tests-drift-green-revert-to-baseline]
---

# ccm_sim：参考实现的 CASO-CFAR 默认值会把 0.4 m 密集组检出打到 3.8/26，切 OS-CFAR 才恢复

**主张**：在 `captures/default_50f`（50 帧）上，把处理链同步成纯 DDM 参考实现的默认（CASO-CFAR）后，密集组检出掉到 **3.8/26**、总点数 541、det/frame 10.7（另有 5 个虚警）；把 cfar 切到 **OS-CFAR（os_rank_ratio 0.25）并经 `ProcessingConfig` 正式字段配置**后恢复到 **21.1/26**、28.3 点/帧——与改动前 HEAD 的 21.1/26、28.1 det/frame、1406 点一致。即：同步上游默认值时，"与参考相同"不能替代按密集目标验收指标做的对照。

**证据（切片命令 ↔ 结果）**
- 参考默认 CASO：`CASO（默认，与 afm761 相同） 密集组 3.8/26 孤立+其他 7.2 (真值 7) 每帧总点 11.0 OS ratio=0.25 …`；同一配置的汇总：`CASO (reference default) | frames 50 | truth/frame 33.0 | det/frame 10.7 | false 5 | pts 541 | pts/frame 10.8 | 42.1 ms/frame`。
- 切换 OS 后：`OS 配置经由正式字段：密集组 21.1/26，每帧总点 28.3`（命令走 `from radar.dsp import FrameProcessor, ProcessingConfig`）。
- 同步前基线：worktree 里跑旧代码 `OLD … | 密集组检出/帧 21.1/26 …`；另一处汇总 `HEAD | det/frame 28.1 | false 0 | pts 1406 | 143.5 ms/frame`。

**边界 / 未验证**
- 单一采集、单次实验（50 帧，33 真值/帧）；数字只作这两个配置在本次采集上的对照，不是统计结论。
- 两臂来自不同命令/配置路径（且 CASO 臂有 5 个虚警、HEAD 为 0，另有 gate margin/contrast 实验的痕迹），切片只给结果标签，**不是严格单变量消融**；"CASO 本身吃掉密集组"的机理归因不在本条证据范围内。
- 本切片未见默认值最终改成 OS 的记录；OS 是作为可加载配置跑通的。
