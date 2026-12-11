---
id: viewer-no-matplotlib-render-ppm-sips
type: lesson
status: validated
scope: project:afm761-dev
domain: data-viz
tags: [matplotlib, ppm, sips, png, viewer, headless-plot]
triggers:
  - "在 afm761-dev/viewer 的 .venv 里 import matplotlib 报 ModuleNotFoundError，要出点云/轨迹图"
  - "只想看一眼点云渲染结果，准备先 pip install 绘图包（失败信号：为出图改动分析环境）"
  - "脚本把画面写成 .ppm，需要转成 PNG 才看得见"
  - "sips 收到 .ppm 这类非 PDF/非常见图片扩展名，怀疑它不支持该输入"
created: 2026-12-03
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23b9e-c400-71ba-872d-f259eac330c2
last_verified: 2026-12-03
superseded_by: null
schema_version: 1
related: [macos-sips-pdf-first-page-use-pdftoppm]
---

# viewer 的 .venv 没有 matplotlib：把画面写成 .ppm，再用 macOS 自带 `sips` 转 PNG

## 主张

`/Users/zodyne/Dev/afm761-dev/viewer/.venv` 里没有 matplotlib（`import matplotlib` → `ModuleNotFoundError: No module named 'matplotlib'`）。要出点云/轨迹快照时，不必为出图去装包：让脚本直接写 PPM（`/tmp/afm761_an/{side_out,side_back,top}.ppm`），再用 macOS 自带的 `sips -s format png <x>.ppm --out <x>.png` 转成 PNG。本例三张 PPM 全部转换成功（`ok side_out ok side_back ok top`，`side_back.png` 16066 B）。

## 为什么

分析脚本跑在项目 venv 里，出图依赖（matplotlib/PIL）是可选件；一旦为了"看一眼"去 pip install，就会改动被分析环境的依赖面（还可能连带 numpy 版本），而这次分析的价值恰恰在于复现原环境的解析/统计结果。PPM 是零依赖的裸位图格式，`sips` 是 macOS 自带，两者组合把"出图"降级成纯文本/字节写入 + 系统工具转换。

## 证据（切片）

- `$ ... .venv/bin/python -c "import matplotlib; print(matplotlib.__version__)" 2>&1 | tail -1; .venv/bin/pip list ...` ↳ `ModuleNotFoundError: No module named 'matplotlib'`
- `$ ... cat > /tmp/afm761_an/render.py ...` ↳ `done` + `... 2520016 Dec  3 20:24 /tmp/afm761_an/side_back.ppm ...`
- `$ cd /tmp/afm761_an && for f in side_out side_back top; do sips -s format png $f.ppm --out $f.png >/dev/null 2>&1 && echo ok $f; done; ls -la *.png` ↳ `ok side_out ok side_back ok top` + `... 16066 Dec  3 20:26 side_back.png`
- 同会话随后还用同一套路出了第二版（`render2.py` ↳ `ok done`）。

## 边界 / 反例

- 切片只证明"PPM → sips → PNG 这条链跑通"，没证明 PPM 是脚本手写还是别的库产出；换到非 macOS 环境就没有 `sips`，得换 ImageMagick/pdftoppm 一类工具。
- 只覆盖静态快照；要做交互/实时可视化仍得回到 viewer 本体或另外装依赖。
- 转 PNG 用 `>/dev/null 2>&1` 吞掉了 sips 的报错，只有 `echo ok` 兜底——如果哪天 PPM 尺寸/格式写错，"静默失败"会表现为没有 ok 行而不是报错，排查时先看目标文件是否生成。
