---
id: replay-parity-check-model-constants-and-warmup-first
type: lesson
status: candidate
scope: global
domain: verification
tags: [parity, replay, model-constants, sha256, warmup, embedded, python]
triggers:
  - "C 库回放与 Python 重算的逐点判决对不上，准备去查浮点/编译器差异"
  - "换模型后 C 侧判决与本地重算出现成批分歧（失败信号：KEEP 计数对不上）"
  - "把生成的模型常量同步进交付库后，想先确认两边是同一份网络文件"
  - "Python 参照实现与嵌入式库的启动预热档位不一致，逐点标签有差异"
  - "回放对账分歧几十到几百点，想知道先对齐什么再谈数值误差"
created: 2026-10-16
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:538dee8c-37cc-4d6e-94ce-dd6716ed2e93
last_verified: 2026-10-16
superseded_by: null
schema_version: 1
---

# C 库与 Python 逐点判决对不上时，先对齐模型常量与启动预热，再谈浮点差异

## 主张

同一算法的 C 库回放与 Python 重算出现逐点判决分歧时，第一步不是查浮点/编译器，而是核对两边是否吃同一份输入配置：模型常量是否同一版本（对 generated C 里的 sha256 或 `cmp` 逐字节），以及启动预热档位是否一致（Python 默认 warmup 与嵌入式库对齐）。本例同步模型常量并让 Python 预热对齐后，6 个场景回放与本地重算分歧全部为 0。

## 为什么

- 生成式模型常量（如 `pcf_model_data.c`）是交付库的一部分，容易只更新了 Python/训练侧而库里还是旧网络；此时两边判决必然成批不同，和浮点无关。
- 启动预热（前若干帧不判决/记忆初始化）是行为差异，不是数值噪声：一边预热一边不预热，前段逐点标签会直接分叉，且只在回放开头显现、极易被当成随机差异。
- 先把这两类「配置性」差异排除，剩下才可能是真正的数值问题（跨平台 mm 级差异另按分层对账处理）。

## 证据（会话切片中的命令 ↔ 结果）

- 未对齐时回放 0914：`回放 C 侧判决（与本地重算分歧 136 点）KEEP: 16768`；更早的旧库为 `分歧 322 点 KEEP: 12242`（cross 旧库 `4 点`）。
- 生成的 C 常量头自带来源指纹：`pcf_model_data.c:6 网络：data/cal/adaptive_mlp.json sha256 fe1cab2a...`；同步动作 `cp embedded/src/pcf_model_data.c libsuc221/.../pcf_model_data.c` 后 `cmp` 逐字节相同。
- 预热对齐：提交记录 `cdf0ec6 收敛点云过滤：重训网络转为现役，嵌入式模型常量更新，Python 对齐库的启动预热`；eval 配置含 `warmup_prior` 字段，并另跑 `*_nowarm.npz` 对照；memory 记录以嵌入式库的启动预热为基准，Python `AdaptiveDecision` 默认随之设定。
- 对齐后回放：`0914 回放 C 侧判决（与本地重算分歧 0 点） suc221 ... 0 点 cross ... 0 点 30m ... 50m ...`。

## 边界 / 反例

- 分歧归零只说明输入配置与预热对齐；跨平台/跨编译器的浮点末位差异仍可能存在（坐标可有 mm 量级差），应另按输出层与容差处理。
- sha256 一致只能证明文件身份，不证明生成配方正确；训练配方与数据版本仍需单独记录。
- 预热是对齐行为契约的一种选择；若嵌入式库改了预热策略，Python 侧必须同步改，否则这条对账会重新漂移。
