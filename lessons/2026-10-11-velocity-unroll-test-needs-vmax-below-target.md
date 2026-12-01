---
id: velocity-unroll-test-needs-vmax-below-target
type: lesson
status: candidate
scope: project:algommw
domain: testing
tags: [algommw, tracking, 解缠, unroll, vmax, test-coverage]
triggers:
  - "给 algommw 的航迹测速解缠（bVelUnroll / prvRunUnroll 状态机）补回归用例"
  - "解缠用例在开/关解缠两档下输出相同（失败信号：断言没有判别力）"
  - "测速结果全为 -999（无效哨兵），要区分是 vmax 配置过低还是解缠逻辑没生效"
  - "审查 test_tracking_p7.c：maxRadialVel 是否配到目标速度以下"
  - "要给一条只在 |v| > vmax 时才执行的分支写测试，先确认输入能越出该分支的定义域"
created: 2026-10-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:4da3e621-ec15-4a02-a2a2-a6a830a9a270
last_verified: 2026-10-11
superseded_by: null
schema_version: 1
related: [algommw-ti-rounding-floor-half-not-c-round, regression-test-red-on-unfixed-code]
---

# 测速解缠的用例必须把 vmax 配到目标速度以下才有判别力

**主张**：航迹速度解缠（unroll）只在 |v| 超出 `maxRadialVel` 时才有事可做。目标真实速度 5.56 m/s、vmax=13.7 时开/关解缠输出相同（`velY=-5.560`），用例恒绿、抓不到分支；把 vmax 压到 5.0（低于目标速度）后，关解缠给出无效哨兵 `-999`、开解缠回到 `-5.563`，用例才有判别力。给解缠状态机补测试必须先确认输入越出 vmax，再用「关→无效 / 开→真实值」加反向对照（短路解缠应断言失败）证明用例真的接到了这条分支。

**为什么**：解缠状态机的输入门限由 `maxRadialVel` 决定，而它在全链里又由波形派生覆盖（切片定位：`core/src/dpu/track/track.c:149` 注释「xMaxRadialVel 由 eChainInit 从 WaveCfg 派生覆盖」）。用默认 profile 的宽 vmax 写用例等于把分支短路掉——测试全绿但覆盖率为 0（本会话正是「解缠状态机(0%)覆盖」的缺口）。

**证据**（本会话命令 ↔ 结果逐字）：
- 诊断打印（正式化前的探针）：`C-diag 基线(-5.56, vmax13.7) velY=-5.560`；`C-diag 关解缠(-5.56, vmax5.0) velY=-999.000`；`C-diag 开解缠(-5.56, vmax5.0) velY=-5.563`。
- 反向对照：`=== 反向对照(解缠被短路,应 assert 失败) === Assertion failed: (fabs( ( double ) xOnNear - ( -5.`；正式版 `=== C 组正式版 === 退出码: 0`。
- 落地提交：`8826907 test(track,doa): 补两个覆盖缺口 —— 解缠状态机(0%)与 1D Process(24%)`（`git log --oneline 434ef3f..HEAD`）。

**边界 / 反例**：
- `-999` 是「速度无效」哨兵，不等于解缠逻辑本身有 bug：先核对 vmax 与解缠开关是否一致，再查状态机实现。
- 本条讲的是「输入要越出被侧分支的定义域」；测试红/绿的方法学（反向对照先行）见 related，两者互补不重复。
- 取整/别名选择等解缠内部语义是另一个坑（见 related `algommw-ti-rounding-floor-half-not-c-round`）。
