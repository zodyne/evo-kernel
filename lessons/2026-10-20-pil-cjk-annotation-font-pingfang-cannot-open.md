---
id: pil-cjk-annotation-font-pingfang-cannot-open
type: lesson
status: candidate
scope: global
domain: image-processing
tags: [pillow, font, cjk, macos, annotation, screenshot]
triggers:
  - "用 PIL 给截图/配图画中文标注，ImageFont.truetype 报 cannot open resource（失败信号）"
  - "PingFang.ttc 路径明明存在，PIL 却打不开，要找替代中文字体"
  - "批量给网页/终端截图加中文步骤说明或图例"
  - "标注脚本换字体后中文变成方块或直接抛异常"
created: 2026-10-20
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:170882de-b80f-4812-9e61-ad720e998ac7
last_verified: 2026-10-20
superseded_by: null
schema_version: 1
related: [pil-crop-xy-order-mismatch-silent-wrong-region, fontspec-enumerate-installed-cjk-faces]
---

# PIL 标注中文：本机 `PingFang.ttc` 打不开，用 `STHeiti Medium.ttc`

**主张**
在这台 macOS 上，`PIL.ImageFont.truetype('/System/Library/Fonts/PingFang.ttc')` 直接抛 `cannot open resource`；同一脚本里 `/System/Library/Fonts/STHeiti Medium.ttc` 可以正常加载。给截图加中文标注时，先候选探测再选字体，不要默认 PingFang 可用。

**为什么**
`fc-list`/路径存在只能证明字体文件在，不等于 Pillow 的 FreeType 能解析这个容器/该路径（TTC 的索引、字体资产权限、Pillow 版本都可能影响）。标注脚本一旦在 `truetype()` 处抛异常，整批图都出不来；而失败信息只有 `cannot open resource`，不会告诉你去换哪个字体。探测一次并把可用字体写死，是让批处理可复跑的最小成本。

**证据（切片命令 ↔ 结果）**
- 字体探测脚本依次试候选路径 → `FAIL /System/Library/Fonts/PingFang.ttc cannot open resource OK /System/Library/Fonts/STHeiti Medium.ttc -rw-r--r--@ 1 z...`（同一轮里 PingFang 失败、STHeiti Medium 成功）。
- 后续标注脚本沿用该字体，批量产出带中文步骤说明的图：`m_step1_form.png (2160, 1606) m_step2_pipeline.png (2160, 1606) ...`。

**边界 / 反例**
- 失败原因未查明（可能是 TTC 索引、字体资产权限或 Pillow 版本）；换机器/换 Pillow 版本要重跑探测，不能把「PingFang 不可用」当全局事实。
- 只验证了默认 `truetype(path)` 调用；带 `index=` 参数或换 OTF 变体是否可用未测。
- STHeiti Medium 只有一个字重，需要粗体/细体层次时得另找字体或描边模拟。

**失败信号（未来命中即该想起本条）**
- `OSError: cannot open resource` 指向 `/System/Library/Fonts/PingFang.ttc`。
- 标注图里中文全是方框/空白，而字体路径存在。
- 批量出图脚本在 `ImageFont.truetype` 一行整体中断。
