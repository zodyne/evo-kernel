---
id: hardware-cost-estimate-from-production-bom-xlsx
type: lesson
status: candidate
scope: global
domain: open-hardware
tags: [bom, xlsx, openpyxl, cost-estimate, production-files, gerber, hardware]
triggers:
  - "给开源硬件项目做物料成本估算、回答『大概多少钱』"
  - "仓库里有 BOM 但文件是 xlsx，不确定在目录树哪一层、怎么批量读"
  - "openpyxl 按 sheet 名 `Sheet1` 打开 BOM 报错/读空（失败信号：工作表名是 `Feuil1` 等本地化名）"
  - "仓库内 grep 不到任何价格，准备拿 README 的 low-cost 形容词当成本依据（失败信号）"
  - "生产文件目录（Production Files / Gerber_* / BOM_*.xlsx）下有多块板，要逐板汇总数量与器件"
created: 2026-09-25
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:e081555c-58f7-415f-9e46-307aea621e82
last_verified: 2026-09-25
superseded_by: null
schema_version: 1
related: []
---

# 硬件成本估算要落到生产文件里的 BOM xlsx（Qty×器件逐项汇总），README 的形容词不算依据

**主张**：给开源硬件项目估成本，抓手是**生产文件目录下的 BOM 表**，不是 README 文字：
把 `*Schematics and Boards Layout/*Production Files*` 下的 `BOM_*.xlsx` 全集用 `glob` 收集，
再用 `openpyxl` 逐文件逐 sheet 打印表名与表头行（`Qty | Value | Device | Package | Parts | Description | MANUFACTURER`），
按 **数量 × 器件单价** 汇总。动手前先确认「仓库内确实没有现成价格」——全库价格类 grep 无命中时，
任何报价只能来自 BOM 明细 + 外部零售价，不能从 README 的 `low-cost` 之类措辞反推。

## 证据（本会话，命令 ↔ 结果）

- `sed -n 150,400p README.md; ls "4_Schematics and Boards Layout/4_7_Production Files" "…"/* | head -60`
  → README 只到「下单打板 / 组装」层面（`### Hardware Assembly 1. **Order PCBs**: …`），无价格
- `cd "/Users/zodyne/Dev/PLFM_RADAR/4_Schematics and Boards Layout/4_7_Production Files" && python3 - <<'EOF' … import glob … import openpyxl …`
  → 输出 `===== Gerber_Main_Board/BOM_Main_Board.xlsx Feuil1 105 7 Qty | Value | Device | Package | Parts | Description | MANUFACT…`
  （即：BOM 就在 `…/4_7_Production Files/<Board>/BOM_<Board>.xlsx`；该表 sheet 名为 **`Feuil1`**，
  表头含数量列 `Qty` 与器件列 `Value/Device/Package/Parts/Description/MANUFACTURER`）
- 同会话 `rg -i -n "…|price|cost|\$[0-9]|USD|€" --glob '!*.v' --glob '!*.csv'`
  → 全库仅命中 `## Resource Cost` 与 `open-source, low-cost`，**仓库内没有任何真实价格数据**
- 末条 assistant 结论 → 3 km 版（AERIS-10N）约 8,000–13,000 美元、20 km 版（AERIS-10E）约 18,000–25,000 美元以上

## 边界 / 反例

- sheet 名来自导出工具，**可能本地化/带后缀**（本例法语 `Feuil1`）；按 `Sheet1` 硬编码会读空。
  正确做法是遍历 `wb.sheetnames` 而不是点名取 sheet。
- BOM 里的 `Value/Device` 常是简明规格（如 `100nF`、`XC7A100T`），同一器件不同封装/批次价格不同，
  汇总时要么按 `Package` 再细分，要么显式声明「按零售价单点估算」——本会话的区间报价就是零售价口径。
- 多板项目（主板 + 射频板 + 供电板…）必须逐 BOM 累加，且不要把 `Gerber_*` 目录当成物料来源。
- 本条的 verified_by=command 只覆盖「BOM 位置/读取方式」；8,000–13,000 美元这类**具体金额**是估价，
  换供应商/年份会漂，引用时须重算。
