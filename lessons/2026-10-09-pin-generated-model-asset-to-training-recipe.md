---
id: pin-generated-model-asset-to-training-recipe
type: lesson
status: candidate
scope: global
domain: reproducible-ml
tags: [model-asset, sha256, deterministic-training, generated-code, embedded, reproducibility]
triggers:
  - "把训练得到的模型 JSON/权重作为运行时或嵌入式常量提交"
  - "生成 C/C++ 模型资产后，担心 Python 训练结果与板上常量漂移"
  - "模型文件被替换但测试仍绿，缺少资产完整性闸门（失败信号）"
  - "需要让同一训练配方重跑并证明权重和验证指标未变"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: test
source: session:c8e572fd-09e9-47a8-8253-ebadf4fab8db
related: [js-port-golden-fixture-machine-eps-gate, bytes-exact-oracle-gate-for-pipeline-port, npz-parity-gate-array-count-must-match-artifact-keys]
last_verified: 2026-10-09
superseded_by: null
schema_version: 1
---
注入对账：无注入，本会话无需裁决。

# 生成模型资产要同时钉住 SHA-256、训练配方和运行时对拍

## 主张

把学习模型用于运行时或嵌入式内核时，不能只提交一个可加载的权重文件：应固定生成命令/随机种子/输入域和验证摘要，给模型资产记录 SHA-256，并让测试断言加载的资产就是该 hash；随后再用同一输入夹具对 Python 参考、生成的 C/C++ 常量和运行时输出做数值/判决对拍。这样模型被替换或生成器漂移时会在资产完整性或 golden 闸门处失败，而不是只在最终效果里静默变化。

## 为什么

会话中训练脚本确定性地生成 `data/cal/adaptive_mlp.json`，输出为仿真 `1,600,000 + 400,000` 点、训练约 `13.7s`，并打印 SHA-256；资产路径随后被钉为 `09e465568bea6ef18b4d4703f293d9ca4100e76e8d3371b4298be9915fcc9dd2`。测试新增 `test_model_asset_is_the_pinned_one`。嵌入式侧再由 `embedded/tools/gen_model.py` 生成 `embedded/src/pcf_model_data.c`，golden 由 `embedded/tools/gen_golden.py` 生成；`make -C embedded verify` 实测 C99/C++11 翻转 0、C99 对 Python 优化版 `|Δ|>1e-3` 为 0，并报告 10 组 PASS。单有 hash 只能证明“加载了哪份文件”，单有 golden 只能证明某次输出相等；两者合用才覆盖资产替换与跨实现漂移。

## 证据

- 切片第 412–415 行：重训命令成功、产出 hash，并把 hash 写入 `python/lib/assets.py`。
- 切片第 529–530 行：新增测试中包含 `test_model_asset_is_the_pinned_one`。
- 切片第 1170–1176 行：`gen_model.py` 写出 C 常量资产。
- 切片第 1212–1221、1352–1355、1662–1664 行：生成 golden 后 `make verify`，C99/C++11 翻转 0、Python 对拍通过，10 个 golden 组合 PASS、FAIL 计数 0。

## 边界 / 反例

- SHA-256 不证明训练配方正确，只证明文件身份；配方和训练数据版本仍需记录。
- golden 由同一个错误的 Python 参考生成时可能共因错误，最好另有物理/人工或独立实现的检查。
- 允许重新训练时应更新 hash、golden 和验证摘要作为同一原子变更，不能只改其中一个。
