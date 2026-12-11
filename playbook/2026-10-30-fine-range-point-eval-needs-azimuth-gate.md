---
id: fine-range-point-eval-needs-azimuth-gate
type: bullet
status: validated
scope: global
domain: radar-diagnostics
tags: [点云评估, 真值匹配, 方位门限, 召回]
triggers:
  - "雷达点云与真值匹配的召回率突然变高，但目视明显不匹配"
  - "左右对称的静止物（路沿 vs 路边车）距离速度都相同"
  - "评估脚本只用距离/速度门限做配对"
  - "要报细距离点评估的召回数字"
created: 2026-10-30
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: capture-2026-10-30-16-59-51-289-7lud
last_verified: 2026-10-30
superseded_by: null
schema_version: 1
related: []
---

# 细距离点评估只用距离+速度门限会把路沿真值配给另一侧的点：必须加方位门限，否则召回虚高

雷达细距离点评估：左右对称的静止物（路沿 vs 路边车）距离、速度都相同，只用距离+速度门限匹配会把路沿真值配给另一侧的点，召回虚高（本例 ~150→~100/200）；评分必须加方位门限（4°）。见 ccm/diagnostics/fine.py
