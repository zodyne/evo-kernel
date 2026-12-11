---
id: opencv-threshold-sweep-component-merge
type: lesson
status: validated
scope: global
domain: opencv
tags: [opencv, connected-components, threshold, blob-merge, cfar-demo]
triggers:
  - "用 OpenCV 阈值 + connectedComponentsWithStats 扫参数，只报了单一阈值的 components 数"
  - "调低阈值后检出数量从 2 变 1，准备判定『目标没了』或『检测变差』（失败信号：单个域面积反而更大）"
  - "想用『检出几个目标』当阈值实验的指标，但没打印每个连通域的面积/包围盒"
  - "阈值实验的输出只有数量没有面积，两档结果无法对比（失败信号）"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23f58-37b6-75d3-88b8-939009982773
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: []
---

# 阈值扫描必须逐档打印连通域数量**和面积**：低阈值是把两个域并成一个，不是目标变大

**主张**：做阈值 + `connectedComponentsWithStats` 的实验时，每档阈值都要同时打印 components 数与每个域的面积；只报数量会把「两个域合并」误读成「目标消失/变强」。本会话同一 demo 图两档对照：`0.65 → 2 个域 [254, 210]`（和 464）、`0.45 → 1 个域 977`；`0.53 → 2 个 [384, 347]`（和 731）、`0.49 → 1 个 860`。低阈值下单个域面积**大于**高阈值两域面积之和，说明是两块粘成一块，而不是某块单纯变大。

**为什么**：连通域对阈值是阶跃响应——两域之间的低洼像素一过阈值就连通，数量与面积同时跳变；而这个跳变在只看「检出 1 个」时和「目标真的丢了 1 个」完全同形。面积对比是零成本的区分证据：合并后面积 ≈ 两域之和（本例甚至更大），目标消失则总面积变小。

**边界 / 反例**：

- 「合并」是从面积对比（977 > 254 + 210、860 > 384 + 347）推出来的，切片没有逐像素连通性证据；要证死需打印两域质心/包围盒，或用 4/8 邻接、形态学开运算复跑对照。
- 面积随阈值升高一般应缩小；本例低阈值面积大于高阈值之**和**，这是判断合并的关键，别只看单档的绝对面积。
- 这些数字来自 `opencv-radar-lab/demo.py` 的演示图，不是真实雷达帧；结论是「实验要打印什么」，不是「这张图的阈值该取多少」。

**证据**（session 01a23f58 切片，命令 ↔ 结果）：

- `cd Dev/opencv-radar-lab && python3 -B - <<'PY' … subprocess.run([sys.executable, …])` ↳ `threshold=0.6500 components=2 areas_in_bins=[254, 210] threshold=0.4500 components=1 areas_in_bins=[977]`
- `cd Dev/opencv-radar-lab && python3 -B demo.py --thresholds 0.53 0.49 --out threshold-exercise.png` ↳ `threshold=0.5300 components=2 areas_in_bins=[384, 347] threshold=0.4900 components=1 areas_in_bins=[860]`
