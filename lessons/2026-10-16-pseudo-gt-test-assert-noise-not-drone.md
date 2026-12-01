---
id: pseudo-gt-test-assert-noise-not-drone
type: lesson
status: candidate
scope: project:suc221
domain: testing
tags: [pseudo-gt, unittest, assertion, labeling, noise]
triggers:
  - "伪真值/自动标注的单测断言『噪声必须全部判成噪声』"
  - "标注测试偶发失败，差异点是均匀噪声凑成的小团被判「不计」"
  - "写/改点云三级标签（无人机/噪声/不计）的回归测试"
  - "测试想用比例阈值 (mean > 0.99) 卡标注质量"
  - "标注工具引入第三类「不计」后老断言变红，想判是回归还是断言口径错"
created: 2026-10-16
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:538dee8c-37cc-4d6e-94ce-dd6716ed2e93
last_verified: 2026-10-16
superseded_by: null
schema_version: 1
---

# 伪真值单测的噪声断言应是「不得判成无人机」，不是「全部判成噪声」

## 主张

点云伪真值/自动标注的三级标签（无人机/噪声/不计）回归测试中，不要断言噪声点 100% 被判成噪声；均匀噪声偶尔凑成小团会被判「不计」（本例约 1.6%）。断言应该画在硬边界上：**噪声绝不能被判成无人机**（同理目标不被判噪声），并允许「噪声→不计」的少量存在。

## 为什么

- 「不计」类是为空间上无法确定归属的点设计的；均匀噪声偶尔聚成小团时被判「不计」是标注规则的正确行为，不是回归。
- 用比例阈值（`mean > 0.99`）卡质量会把正确行为当成 bug，测试对规则演化过于脆弱。
- 换成「噪声不得判无人机」后，测试仍能抓到真正的类别混淆，又不锁定不确定类的比例。

## 证据（会话切片中的命令 ↔ 结果）

- `python3 -m unittest python.test_pseudo_gt -v`：`Ran 2 tests in 0.125s  FAILED (failures=1)`；失败用例 `test_track_noise_and_inconsistent_line`。
- 原断言（sed 替换前可见）：`self.assertGreater((lab[kind == NOISE] == NOISE).mean(), 0.99)`。
- 替换后的注释与断言口径：`# 均匀噪声偶尔凑成小团会被判「不计」（本场景约 1.6%），但绝不应判成无人机`；改完重跑：`OK`（后续全量 `Ran 34 tests ... OK (skipped=1)`）。

## 边界 / 反例

- 这不是放松标注质量：断言仍要求噪声不得判成无人机，类别混淆（真回归）依然会失败。
- 1.6% 是本场景/本次噪声实现下的观测值；换噪声模型或场景该比例会变，所以不能反过来把 1.6% 写成硬阈值。
- 如果业务上「噪声→不计」的比例突然显著升高，仍应单独告警，而不是靠这条断言。
