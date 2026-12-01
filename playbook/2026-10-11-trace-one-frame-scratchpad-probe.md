---
id: trace-one-frame-scratchpad-probe
type: playbook
status: validated
scope: project:algommw
domain: debugging-method
tags: [probe, pipeline, scratchpad, frame-trace, python-c]
triggers:
  - "接手一条多级雷达处理管线（Range FFT→Doppler→CFAR→DOA），不确定每一级中间量的口径与 Python/C 交界"
  - "只想读代码理解数据流，却说不清一帧数据在各级实际长什么样（失败信号）"
  - "被要求保持仓库只读，但仍需要对一帧数据做端到端追踪"
  - "在跑 ctest/--check 之前，想先拿到各级中间量的实际数值"
  - "面对 5 级链路要快速建立端到端认知，不想先通读 C 核源码"
created: 2026-10-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:4f8f7e80-e05d-40fa-a485-de6f7a83aa55
last_verified: 2026-10-11
superseded_by: null
schema_version: 1
related: [probe-label-reconcile-gate-before-breakdown]
---

# 用 scratchpad 里的「追一帧」探针脚本建立多级管线的端到端数据流认知

## 主张（一句话）

理解陌生的多级信号处理管线时，写一个一次性「追一帧」探针脚本放在 scratchpad（不进仓库），对同一帧逐级打印中间量与 Python↔C 交接，能在不改仓库、不跑 ctest/--check 的情况下直接读到各级数据口径。

## 为什么

读 C 核 + Python 绑定只能得到静态结构，无法回答「这一帧在各级实际是什么值、谁生产谁消费」；逐级打印把 5 级流转与绑定层交接变成可读输出，且脚本与仓库隔离，不触发只读约束、不需要清构建产物。

## 证据（切片命令 ↔ 结果）

- 切片「写/改文件」唯一文件：`/private/tmp/claude-501/-Users-zodyne-Dev-algommw/4f8f7e80-e05d-40fa-a485-de6f7a83aa55/scratchpad/traceframe.py`。
- `python3 .../scratchpad/traceframe.py` 输出分节：`0. 配置与内存归属` 等；两轮 heredoc 改脚本后输出 `3. eChainDoppler:Cube_t → RdMap_t(对 chirp 维再做 FFT,各 RX 合并成幅度图)`、各类中间量统计与 `frame 300 中位数 8.84 ... CFAR ... 检出 27 点`。
- 末条 assistant：「它能把数据怎么在 5 级之间流转、Python 和 C 怎么交接直接打印出来。我用它跑了 SR61 的第 300 帧和第 700 帧,也跑了 AFM761 的第 300 帧,三次都能正常出结果。我没有跑 ctest 和 --check,因为脚本放在 scratchpad,没有改仓库。」

## 边界 / 反例

- 探针输出是脚本自报的中间量，只能作理解/口径证据，不替代 ctest/--check 的正确性门禁；脚本里的标签/口径假设要与生产实现交叉核对（见 related）。
- 脚本放在 scratchpad（或 /tmp）才能保证仓库只读；一旦需要落在仓库内，就走正常修改与验证流程。
- 该手段在 SR61/AFM761 共 3 帧上跑通，未覆盖所有配置/阵列；换 profile 后先确认探针仍能跑完。
