---
id: ccm-preset-scene-numbers-authoritative-in-tests
type: lesson
status: candidate
scope: project:ccm
domain: testing
tags: [ccm, tests, docs, scenarios, regression]
triggers:
  - "改 ccm 的预设场景/仿真参数后，docs 导读里的数字对不上"
  - "要在 ccm 导读里写一个新场景的现象与数字，不确定以谁为准"
  - "怀疑 ccm 文档里的距离/速度/检出数已过期（失败信号：与 tests/unit/test_live.py 断言不一致）"
  - "给 ccm 的 live.py 新增 LiveScene 预设场景"
  - "汇报/论文要引用 ccm 导读里的数字"
created: 2026-10-28
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:dfe37a56-d101-48fc-baf0-3e1e44228ba2
last_verified: 2026-10-28
superseded_by: null
schema_version: 1
related: [doc-selfreported-counts-drift, lesson-2026-09-26-ccm-coupling-doc-repro]
---

# ccm 预设场景里的数字以 `tests/unit/test_live.py` 为准，不以致读文档为准

**主张**：ccm 的预设场景（`ccm/live.py` 的 SCENARIOS / 导读文档里描述的现象）数字，权威来源是 `tests/unit/test_live.py` 的场景断言。改场景参数时测试与导读要同步改；文档数字和断言冲突时先跑测试、以测试为准，不要反过来为了迁就文档去放松断言。

**为什么**：`test_live.py` 的模块 docstring 直接写「每个预设场景说明里写的现象（导读的数字以此为准）」，即导读里的距离/速度/检出数不是叙述性文字，而是有回归背书的期望值。知道这一点，改参数后出现数字不一致时就不会先怀疑代码，也不会把文档当成事实源改测试。

**边界**：切片里只看到 docstring 与 grep 出的测试函数名（`test_scene_target_geometry` 等），**没有跑 pytest 的结果**，所以本条只到“约定存在”这一级，不能证明这些断言当前全绿。

**证据（切片命令 ↔ 结果）**：
- `grep -n "def |SeparableEchoModel|process_frame|LiveSource" tests/unit/test_live.py` → `16:def _run(scene: LiveScene, frames=range(2)):`、`26:def test_scene_target_geometry():`、`40:d…`（场景类测试成组存在）
- `sed -n 1,80p tests/unit/test_live.py` → docstring：「在线连续仿真：场景描述、逐帧现算的帧源、一阶模型预测，以及每个预设场景说明里写的现象（**导读的数字以此为准**）。」
- `grep -n "SCENARIOS|场景|LiveScene(" ccm/live.py` → `1:"""在线连续仿真：按场景描述逐帧现算 ADC 的帧源（不写盘），以及用来熟悉 CCM 处理过程的预设场景。`
