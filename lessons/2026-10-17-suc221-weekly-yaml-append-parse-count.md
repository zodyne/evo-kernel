---
id: suc221-weekly-yaml-append-parse-count
type: lesson
status: candidate
scope: project:suc221
domain: project-management
tags: [suc221, 周报, yaml, safe-load, incremental-write, verification]
triggers:
  - "向 state/suc221-weekly-data-v2.yaml 的某一周逐条追加周报条目"
  - "刚往 YAML 里插了缩进敏感的 weeks/summary 结构，准备直接跑 gen_weekly_report_v2.py"
  - "生成器报 KeyError 或产物条目数不对，但不确定是哪一条写坏了（失败信号）"
  - "要证明本周 entries 数量和明细与录入一致"
created: 2026-10-17
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:b2ad9003-85bb-4b7c-ab8d-4a9d864b56bd
last_verified: 2026-10-17
superseded_by: null
schema_version: 1
related: [report-generator-extend-via-optional-data-field]
---

# 周报 YAML 每追加一条就 safe_load + 打印条目数，再跑生成器

## 主张

向 `state/suc221-weekly-data-v2.yaml` 的某一周逐条追加周报条目时，每加一条就 `yaml.safe_load` 并打印该周的 `entries` 数量与明细；本次 W43 按 `entries = 3 → 4 → 5` 三次校验都 OK 后才跑生成器。缩进/层级错误因此能在写入点暴露，不会拖到 xlsx 生成阶段才以 KeyError 或条目缺漏的形式出现。

## 为什么

YAML 的周块是缩进敏感结构（`weeks:` → `W43:` → `entries:` → 列表项字段），一条缩进错位就可能让后续条目挂到错误层级；`gen_weekly_report_v2.py` 只会在读不到预期字段时失败，报错位置离写入点很远。逐条 `safe_load` + 打印该周条目数与明细，是把「结构合法」和「内容进对周」一起校验，成本只有一条 `python3 -c`。

## 证据（切片命令 ↔ 结果）

- 全文件解析：`YAML OK; weeks: ['W39', 'W40', 'W43'] date_range: 2026-10-12 ~ 2026-10-16 summary keys: ['信号处理模块', '数据处理模块']`。
- 第 1 条后：`W43 OK, entries = 3　· 信号处理 | 点云抑制算法 | 唐富强　· 软件接口 | FPGA 算法适配开发 | 熊家令　· 数据处理 | 跟踪算法优化 | 赖惠镇`。
- 第 2 条后：`W43 OK, entries = 4　· … 信号处理 | 天线设计 | 蒋学良 …`。
- 第 3 条后：`W43 OK, entries = 5　· … 硬件 | 天线设计 | 蒋学良 | 2 发 8 收天线方案一 …`。
- 校验通过后才生成：`python3 scripts/gen_weekly_report_v2.py --week W43` → `✅ 已生成: …/reports/无人机避障雷达_W43_周报.xlsx　Sheet 1: 进度与问题追踪 (12 项)`。

## 边界 / 反例

- 本次三次校验都通过，没有失败样本；不能据此说这套校验能抓到所有错误。`safe_load` 只保证 YAML 合法，重复条目、字段缺失但结构合法、条目挂到错误周（语义错位）都需要额外的字段/周次断言。
- 条目数与明细来自校验脚本自报，本次未与生成器内部读取结果逐条对账；产物侧另有 openpyxl 回读（`Sheet 1` 显示 12 项）。
- 只验证了 W43 这一周的逐条追加；批量插入整周块或多周同时改的写法未验证。
