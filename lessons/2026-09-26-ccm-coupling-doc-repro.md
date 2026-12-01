---
id: lesson-2026-09-26-ccm-coupling-doc-repro
type: lesson
status: candidate
scope: project:ccm_sim
domain: reproducible-simulation-docs
tags: [latex, xelatex, adc, simulation, verification]
triggers:
  - "为信号处理仿真写带图 LaTeX 说明并交付 ADC 数据"
  - "从仓库根目录编译 LaTeX 后图片找不到"
  - "需要确认报告数字与代码、JSON、CSV、测试一致"
  - "仿真命令复用已有 bin 但文档声称会重新生成"
created: 2026-09-26
evidence: {helpful: 0, harmful: 0}
verified_by: test
source: session:/Users/zodyne/.claude/projects/-Users-zodyne-Dev-ccm-sim/644ccb0a-4a5b-4a9f-893b-5eac3339d697.jsonl
last_verified: 2026-09-26
superseded_by: null
schema_version: 1
related: []
---

带相对 `\\graphicspath` 的 LaTeX 仿真说明必须从 `.tex` 所在目录编译，并把“代码声明—生成数据—图表汇总—回归测试—LaTeX 日志”作为同一条证据链核对；从仓库根目录编译会把相对图片路径解析到根目录而报 `fig1_waveform.png not found`，即使从文档目录重编译可以成功。仿真输出应明确区分“复用已有 `adc.bin`”与“重新生成”，CLI 文档要以实际 argparse 定义为准（本次 `coupling` 没有 `--scene`，`simulate --scene coupling` 默认开启硬件非理想）。

**Why:** 本次先从仓库根目录编译得到图片缺失，改到 `docs/ccm_coupling` 后 14 页 PDF 成功；最终 35 个测试通过，两个 6,291,456 字节 `adc.bin`、汇总 JSON 与图表数据均完成核对。一次后台对抗审查因代理超时没有结果，不能把空结果当成审查通过，必须回到本地可复验命令。

**How to apply:** 交付前先从文档目录运行 `latexmk -g -xelatex -interaction=nonstopmode -halt-on-error <file>.tex`，检查硬错误、未定义引用、缺字和 overfull；再从仓库根目录运行目标 pytest。对复用型生成器同时检查已有输出下的 `generated`/复用分支和 argparse 实际选项，文档不要写不存在的命令参数或把相对路径写成可从任意 cwd 编译。
