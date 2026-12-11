---
id: matlab-source-config-vs-pcode-stage-config
type: lesson
status: validated
scope: global
domain: matlab-python-migration
tags: [matlab, pcode, config, parity, scipy, golden]
triggers:
  - "把 P-code 入口（如 maw_func_cfg）的配置层移植成 Python，手上只有可读的源 .m"
  - "配置对拍出现同字段两值，不知道信哪一边（失败信号：cfar_cfg d_delnum 10 vs 7、d_center 67 vs 22）"
  - "想只按可读 .m 公式推导配置字段，就宣布配置层与 MATLAB 等价"
  - "移植的 derive_* 函数返回值被下游当成 P-code 转换后的阶段配置使用（失败信号：阈值/索引整体偏大）"
  - "要决定配置层的 golden 取源 .m 公式还是 MATLAB 运行产出的 .mat"
created: 2026-12-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a236ab-5648-73b6-b1a4-4183ff6c4833
last_verified: 2026-12-05
superseded_by: null
schema_version: 1
related: [matlab-pcode-equivalence-via-mat-probe-roundtrip, parity-small-known-case-before-full-size, unverified-input-shape-explicit-optin-warning]
---

# 可读 .m 算出来的配置值 ≠ P-code 运行时的阶段配置值；阶段配置的 golden 只能取 MATLAB 运行产出的 .mat

## 主张

入口是 P-code（`maw_func_cfg(fdict)`）而源配置 `.m`（`case_cfg_func*.m`）可读时，按源 `.m` 公式派生出的字段只是**源配置字段**；P-code 转换后的**阶段配置**可能与之不同（本次 `cfar_cfg` / `nci_cfg` 的 `d_delnum`、`d_center` 两侧数值不一致）。

所以配置层移植要分两步对账，不能合成一步：

1. 源配置字段 ← 对 `case_cfg_func*.m` 公式（可读、可逐字段核）；
2. 阶段配置 ← 只认 MATLAB 实际运行产出的 `.mat`（P-code 跑过之后落盘的值）。

把「源 .m 公式算出的值」直接当成阶段配置交付（或写成断言），会在 P-code 的转换环节丢一致性，且测试表现为个别字段差固定倍数/固定量，不是浮点误差。

## 证据（切片命令 ↔ 结果）

- 远端 MATLAB 产出阶段配置后拉回：`scp ... '<win-host>:C:/Users/lycan/AppData/Local/Temp/maw_adk_pi_20261202165010/config_7t16r_speed_probe.mat' /Us…` → 打印的差异行为 `cfar_cfg d_delnum 10 7  cfar_cfg d_center 67 22  cfar_cfg fs_delnum 10 7  nci_cfg d_delnum 10 7  nci_cfg d_center 67 22`：同一字段两值，是整型/索引级偏差，不是容差级偏差。
- 该 `.mat` 是远端 MATLAB 跑出来的（`ssh ... "matlab -batch \"cd('C:/…/maw_adk_pi_20261202165010'); addpath('."`），回传后 `whosmat` 能列出 `cfar_cfg / compress_cfg / dbf_cfg / doa_cfg …` 这些 struct，说明拿到的是 P-code 路径下的真实配置而不是本地二次构造。
- 另有一路只用可读 `.m` 与厂商参考件：`python3 -c "… loadmat('/…/reference/3t4r/00_config.mat') … pprint …"` → `pre_propcess_cfg {'dc_rm_en': 0, 'chirp_num': 64, …}`；这条只给源配置字段，给不出阶段配置。
- 会话末条 assistant 自述该派生能力的边界：`derive_case_fields()` 按两个可读 `.m` 的共同公式计算裁剪后长度、Hanning 窗、功率统计索引、TDM 杂波中心和角度搜索范围，「返回的是**源配置字段**，不是 P-code 转换后的阶段配置」。
- 收尾 `cd …/maw_adk_python && python3 -m pytest -q` 仍为红（输出停在 `def _compare(c…` 的差异回显），而单文件 `pytest tests/test_config.py -q` 是 `..........  [100%] 10 passed` —— 只按源 `.m` 推导的单测全绿，掩不住阶段配置对拍未收敛。

## 边界 / 反例

- 本条只主张「两侧值不同 → 阶段配置以 MATLAB 运行产出为准」，**没有**在切片里验证 P-code 具体做了哪种变换（钳位/换算/按实际维度裁剪）；变换语义仍需逐字段探针确认（见 related 的 `.mat` 探针往返流程）。
- 不适用于入口源码可读、无 P-code 的 MATLAB 链路：那时 `.m` 公式就是权威。
- 本次切片结束时阶段配置对拍**未收敛**（全量 pytest 红），不要据此条目声称配置层已等价。
- 同型排查要按「字段级两值」打印，而不是整体 dict/数组相等断言；后者失败时只回显数组 repr，看不出是哪个字段。
