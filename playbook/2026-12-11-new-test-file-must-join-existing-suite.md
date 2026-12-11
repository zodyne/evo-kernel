---
id: new-test-file-must-join-existing-suite
type: lesson
status: validated
scope: global
domain: python-testing
tags: [pytest, 验收, 假绿, 新增测试, 测试覆盖]
triggers:
  - "给新功能新增 tests/test_<feature>.py 后，验收只跑了改动前就存在的测试文件（失败信号：既有文件 5 passed 就写『完成』）"
  - "同一次 pytest 调用里加进新增测试文件后，结果从全绿变成 F.F...FF（失败信号：新路径此前根本没被执行过）"
  - "准备用『旧套件全绿』当视频录制/时间轴这类新增数据路径的验收证据"
  - "仓库里新旧两批测试文件并存，报验收结论时说不清哪一次调用包含了新增用例"
created: 2026-12-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23565-9391-774c-89d3-42020d655439
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [pytest-importorskip-guard-green-means-skipped, probe-scripts-not-test-deps-rerun-full-suite, regression-test-red-on-unfixed-code]
---

# 既有测试文件全绿不构成新功能的验收证据：新增测试文件必须并进同一次 pytest 调用

**主张**
新增功能（本次是 VFR 录制 + 时间轴播放，新增 `tests/test_video_timeline.py`）的验收命令必须是
`pytest -q tests/test_video.py tests/test_video_timeline.py` 这种**同一次调用同时包含新旧文件**的形式；
只跑改动前就存在的 `tests/test_video.py` 得到的 `5 passed` 是假绿——把它当验收证据会漏掉 4 个失败。

**为什么**
`tests/test_video.py` 只覆盖旧路径，它绿只说明旧路径没被弄坏，和新增代码一行都没关系。切片里的顺序正好是这个反例：
`test_video.py` 单独跑 `5 passed in 0.78s`，把新增文件并入同一条命令后立刻 `......F.F...FF.`（4 个 F）。
也就是说「绿」与「功能可用」之间差的是**新增用例有没有进这次调用**，而不是断言写得多细。
把新增文件写成独立一次调用也有同样风险：两次各自绿不能替代一次合并跑（本轮正是在同一条命令里反复跑才收敛到 25 passed）。

**证据（切片命令 ↔ 结果）**
- `QT_QPA_PLATFORM=offscreen .venv/bin/python -m pytest -q tests/test_video.py` → `.....  [100%] 5 passed in 0.78s`
- `QT_QPA_PLATFORM=offscreen .venv/bin/python -m pytest -q tests/test_video.py tests/test_video_timeline.py` → `✗ ......F.F...FF.  [100%] =================================== FAIL`（同一套命令，仅多了一个新文件）
- 同一命令继续迭代：`............... 15 passed in 0.99s` → 中途再红一次 `........F.............` → 最终 `25 passed in 1.64s` / `25 passed in 1.61s`（连跑两次同结果，才算收口）。

**边界 / 反例**
- 本条的对比只依赖「5 passed → 并批后 4 个 F」这一对结果；切片里后续的用例条数在 15 / 17 / 23 / 25 之间变动（新文件在会话中被持续扩写），**不能**用条数变化去推断覆盖率，也不能反推这 4 个 F 具体是代码 bug 还是用例写错——切片没有区分。
- 「并批跑」只保证新用例被执行，不保证断言有判别力；新增用例第一次就跑绿时仍需回看它是否在未修复代码上红过（见 `regression-test-red-on-unfixed-code`）。
- 全量 `pytest -q` 在数据夹具缺失的仓库里会因别的原因红，那时也不能只看总绿/总红（见 `spc865-full-suite-red-data-fixture-missing`）。
- 本条不主张「新增文件越多越好」：并进同批的应是覆盖本次改动路径的用例。

**失败信号（未来命中即该想本条）**
- 验收报告里只有 `5 passed`，而本次新增的测试文件没出现在任何一条命令里。
- 把「旧套件全绿」写成「新功能已完成」。
- 新增文件与既有文件是两次独立 pytest 调用，各自绿，却没有任何一次调用同时含两者。
