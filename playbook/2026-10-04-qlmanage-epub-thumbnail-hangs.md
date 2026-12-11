---
id: qlmanage-epub-thumbnail-hangs
type: lesson
status: validated
scope: global
domain: macos-tooling
tags: [qlmanage, epub, 缩略图, 挂死, headless-chrome, macos]
triggers:
  - "要给 EPUB / 电子书文件出封面缩略图做交付前预览"
  - "qlmanage -t 跑了几分钟没有任何输出、进程不退出（失败信号：命令超时/被强杀）"
  - "准备把 qlmanage 放进自动化脚本或批量转换流程里"
  - "要用无 GUI 的方式把 EPUB 封面渲染成 PNG"
created: 2026-10-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0f181-5636-72c4-96c3-65b9feb865c1
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [playwright-chromium-arm64-binary-path, epub-mathml-render-probe-via-headless-chrome]
---

# 别用 qlmanage -t 给 EPUB 出缩略图：实测 300 秒不返回，改用 headless Chrome 截图

## 主张

`qlmanage -t -s 600 -o /tmp/ql "<book>.epub"` 在本次对 1.14 MB 的 EPUB 产物上直接卡死：命令 300 秒无输出、被强杀（终态 `✗ Command timed out after 300 seconds`），只好 `pkill -f qlmanage` 收尾。要 EPUB 的封面/首页位图，走「解压 EPUB 或直接对产物 + headless Chrome 截图」，别把 qlmanage 放进任何无人值守或带超时的流程。

## 为什么

qlmanage 是 Quick Look 的壳，行为不透明、无超时参数、失败时既不报错也不退出——在脚本里表现为「静默挂住」，只能靠外层 timeout 兜底，排查成本全落在怀疑自己命令写错上。而 headless Chrome 是同步返回、有明确输出文件和大小的：同一天用 Chrome for Testing 截封面一次成功，`406744 bytes written to file /tmp/shots/cover.png`。

## 证据（切片命令 ↔ 结果）

- 挂死：`cd ... && qlmanage -t -s 600 -o /tmp/ql "TI_mmWave_SDK_3.6_信号处理核心算法手册.epub" 2>&1 | tail -3; ls -la /tmp/ql/ 2>/dev/null` → `✗ Command timed out after 300 seconds`。
- 收尾：`pkill -f qlmanage 2>/dev/null; echo "qlmanage 已停"` → `qlmanage 已停`（该命令整体 exit 1 是因为同行的 `which java epubcheck` / `ls /Applications | grep` 无命中，不是 qlmanage 报错）。
- 替代路径可行：`CHR=".../chromium-1234/chrome-mac-arm64/Google Chrome for Testing.app/Contents/MacOS/Google Chrome for Testing"` 跑 `--version` 得 `Google Chrome for Testing 151.0.7922.34`，同一轮写出 `406744 bytes` 的 `/tmp/shots/cover.png`。

## 边界

- 只有这一次观察，**未定因**：不知道是 qlmanage 对 EPUB 这个类型本身有问题、还是与这本 1.14 MB / 含 MathML 的产物有关、还是环境偶发；也从未拿到 `/tmp/ql/` 下的任何产物。所以本条不主张「qlmanage 一律不能用」，只主张「对 EPUB 出图时不要依赖它，且必须套超时」。
- 替代方案的截图用法与路径细节见 related `playwright-chromium-arm64-binary-path`。
