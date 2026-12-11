---
id: pyqtgraph-light-bg-additive-blend-washes-out-cloud
type: lesson
status: validated
scope: global
domain: pyqtgraph
tags: [pyqtgraph, opengl, gloptions, blending, pointcloud, visualization]
triggers:
  - "pyqtgraph.opengl 里把 3D 画布改成浅色/白色后，密集点云整体发白、看不出颜色层次（失败信号：调点色和高饱和度都没用）"
  - "GLScatterPlotItem / GLLinePlotItem 的半透明叠加在浅底上把点云洗成一片白"
  - "需要按 item 覆盖 pyqtgraph 的 translucent / opaque 混合预设（glOptions）"
  - "from pyqtgraph.opengl.GLGraphicsItem import GLOptions 后再带 GL_DEPTH_TEST 一起 import 报 ImportError"
  - "点云查看器从深色主题改浅色主题后，渲染结果与预期相反"
created: 2026-10-22
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:ef7907c6-b843-4dc9-a9b5-471500e3382b
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [pyqtgraph-opengl-submodule-explicit-import, cocoa-platform-verify-gl-render-errors]
---

# 浅色画布上点云被「洗白」是混合模式问题，不是点色问题：按 item 覆盖 glOptions

**主张**
pyqtgraph.opengl 的散点/线段默认走半透明相加式叠加，在深色背景上没问题；同一套画布改成浅灰底之后，密集点云会被叠加洗成白色，**换更高饱和的点色、加大 alpha 都救不回来**——要改的是该 item 的 `glOptions`（混合模式/深度测试），而不是颜色表。`GLScatterPlotItem`/`GLLinePlotItem` 的构造函数都是 `(self, parentItem=None, **kwds)` 并且内部 `kwds.pop('glOptions', …)`，所以按 item 传 `glOptions=` 是合法入口；预设可从 `GLOptions` 取（`opaque` / `translucent` 两套）。

**为什么**
浅底上的相加混合相当于「每个点都往背景上加亮度」，点越密越接近纯白，颜色差异被加法抹平；深底上加法只会让亮部更亮，所以同一份代码在深色主题下看起来正常。这也解释了为什么改色表是无效动作：问题在合成阶段，不在顶点颜色。

**证据（切片命令 ↔ 结果）**
- 主题演进留下了对照：`[main 488b174] viewer_stream：3D 画布改深色、UI 改浅灰…` → 之后 `[main f5d78f9] viewer_stream：浅灰画布 + 高饱和点云、暖灰 UI…`（浅底 + 高饱和色，仍不行）→ 最终 `[main 50dd98c] viewer_stream：修复浅色画布上点云被 additive 混合洗白  2 files changed, 24 insertions(+), 9 deletions(-)`。
- 预设内容：`from pyqtgraph.opengl.GLGraphicsItem import GLOptions; print(GLOptions)` → `{'opaque': {GL_DEPTH_TEST: True, GL_BLEND: False, GL_CULL_FACE: False}, 'translucent': {GL_DEPTH_TEST: True, GL_BLEND: …`（`translucent` 才开 `GL_BLEND`）。
- 入口确认：`inspect.signature` → `scatter: (self, parentItem=None, **kwds)  line: (self, parentItem=None, **kwds)`；源码 `GLLinePlotItem.py:33: glopts = kwds.pop('glOpti…`。
- 走弯路的一步：`from pyqtgraph.opengl.GLGraphicsItem import GLOptions, GL_DEPTH_TEST` → `✗ Exit code 1 … ImportError: cannot import name 'GL…`；`GLOptions` 里有 `GL_*` 键，但那些常量不在该模块的导出里，不能顺手一起 import。

**边界 / 反例**
- 因果来自本次提交信息（「additive 混合洗白」）与主题/修复的先后顺序，**没有前后两张渲染图的像素对比**，也没有单独的最小复现；换 pyqtgraph 版本或换 Qt 的 GL 后端要重验。
- 改 `glOptions` 会连带影响深度测试与遮挡关系：把 `GL_BLEND` 关掉（走 `opaque`）能解决洗白，但半透明叠加的层次感也没了；在浅底上更稳的是保留 `GL_BLEND`、显式指定标准 alpha 混合函数，而不是直接套 `opaque`。
- 只在 macOS + 本机 pyqtgraph（`/opt/homebrew/lib/python3.14/site-packages/pyqtgraph`）上验证；离屏 `QT_QPA_PLATFORM=offscreen` 渲染出的图能不能代表真实窗口，另见 `cocoa-platform-verify-gl-render-errors`。

**失败信号（未来命中即该想起本条）**
- 浅色/白色 3D 画布上点云是一团白，缩到远景更白，调 `color`/`alpha`/`size` 全无改善。
- 同一点云换深色背景就正常。
- 只有密集区域发白，稀疏区域颜色正常 —— 典型的叠加饱和。
