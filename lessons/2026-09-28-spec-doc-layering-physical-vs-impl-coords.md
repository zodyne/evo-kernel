---
id: spec-doc-layering-physical-vs-impl-coords
type: lesson
status: candidate
scope: project:spc865
domain: documentation
tags: [spc865, 规格书, 阵列坐标, 半波长, 分层记录, 溯源]
triggers:
  - '给 SPC865（或类似雷达）写/审对外技术规格书，要从采集资料与 PDF 图面整理阵列与波形参数'
  - '原始资料没有定义阵列坐标的单位/正方向/Tx-Rx 参考原点，但想照抄软件实现里的半波长坐标'
  - '规格书里混进了 config.py 行号、函数名、raw lane 映射这类实现细节，准备删还是留'
  - '采集资料/公式推导的抽象坐标与 PDF 物理图面数据要放进同一张参数表，读者分不清哪条有资料出处（失败信号）'
created: 2026-09-28
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:9d325679-c33f-4086-bc2e-de72dad013dc
last_verified: 2026-09-28
superseded_by: null
schema_version: 1
related: [algommw-array-coords-half-wavelength-units, docs-code-path-refs-existence-scan, extraction-brief-provenance-baseline]
---

# 对外规格书只写资料里有出处的物理量；软件实现的半波长坐标假设与 PDF 图面分层记录

## 主张

从采集资料/PDF 图面整理对外技术规格书时，只写资料里明确给出的物理量原始值；软件实现里的抽象阵列坐标（半波长单位、正方向、Tx/Rx 参考原点、PCB 标签映射）在资料没有给出完整定义时**不得**写进规格书。图面物理值与实现抽象必须分层记录，规格书不描述软件文件、程序接口、源代码行号或通道实现映射。

## 为什么

采集资料（PDF 图面）与软件实现用的不是同一套坐标语言：实现里的半波长单位、方向约定、参考原点在资料中没有完整定义，读者无法从规格书追溯到出处。把实现假设混进对外规格书，等于把未经资料确认的约定包装成规格值——后续任何人按这份文档复核都会先踩坐标单位/方向的坑；分层记录后，规格书里的每个数值都能指到一份资料的打印值。

## 证据（本会话命令 ↔ 结果）

- `rg -n -i '(代码|config\.py|doa\.py|dsp\.py|io\.py|README|tests|Python 主路径|legacy|raw lane|软件实现|代码值|…)' docs/SPC865_RADAR_SPEC.tex` → `234:采集资料与公式推导中的抽象阵列坐标必须与 PDF 物理图面分层记录。现有软件实现曾采用半波长单位的坐标假设，但 PDF 没有给出足以确认该单位、正方向、Tx/Rx 参考原点及 PCB 标签映射的完整定义；因此本规格书不把该抽象假设扩…`
- 同一文件第 35 行自述：`本文是一份独立的技术规格说明，不描述软件文件、程序接口、源代码行号或通道实现映射。数值优先采用设计资料中的原始打印值；不同资料之间存在差异…`
- 收尾复查同类关键词只剩上面两处自述；`latexmk -xelatex -interaction=nonstopmode SPC865_RADAR_SPEC.tex` → `rc=0`，PDF 10 页（`pdfinfo` 的 `Pages: 10`）。

## 边界 / 反例

- 只约束**对外规格说明**类文档；内部架构/移植/对拍文档需要代码位置与实现映射，不适用本条。
- 「分层」不是「删除」：半波长坐标假设可以留在代码注释或内部文档，只是不放进规格书；实现侧另有条目 `algommw-array-coords-half-wavelength-units` 记录半波长单位本身的坑。
- 本条是会话内的文档纪律判断（`verified_by: human`），切片只证明文档被这样写、关键词复查通过，没有读者实验证明混写必然致错。
- 资料之间数值有差异时按规格书自述取「原始打印值」并注明出处；不要用代码算出的值去补资料缺口。

## 失败信号（未来命中即该想起本条）

- 规格书参数表里出现 `spc865/config.py:85--118` 这类代码位置、函数名或 raw lane 映射。
- 想写「阵列坐标为 `{0,7,12,14,17,21,26,31}` 半波长」但资料里找不到单位/正方向/参考原点的定义。
