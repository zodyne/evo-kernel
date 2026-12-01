---
id: library-adoption-answer-grounded-in-callsite-grep
type: lesson
status: validated
scope: global
domain: tech-selection
tags: [grep, tech-selection, callsite, opencv, opengl, pyqtgraph]
triggers:
  - "用户问『A 库和 B 库哪个更值得学 / 哪个更能用到我的日常开发』这类技术选型问题"
  - "要判断某库是否已在目标仓库里被真实使用，手上只有 `rg -l -i '<库名>'` 的文件级命中"
  - "宽匹配命中的文件全是 spec / docs / 测试，没有一个是调用点（失败信号：把文本提及当使用）"
  - "给『该补哪个技术栈』下结论前，需要先量化现有栈的调用点分布"
created: 2026-12-01
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23096-8384-7778-b1a8-5bada2e52cdf
last_verified: 2026-12-01
superseded_by: null
schema_version: 1
related: [doc-self-hit-fakes-implementation-evidence, callsite-count-includes-prefix-sibling-function, symbol-gate-filters-third-party-gui-libs]
---

# 「该学哪个库」要用调用点 grep 回答，不是裸库名的文件级命中

**主张**：回答"X 库 vs Y 库，哪个更值得投入"这类问题时，先在目标仓库做两级 grep：① 宽匹配看分布 `rg -l -i 'x|y|...' -g '!*.bin'`；② 调用点看真相 `rg -n 'cv2\.|from <pkg> import'`。宽匹配落在打包 spec / docs / 冒烟测试里只是**文本提及**；调用点零命中就说明该库不在现有栈里，学习优先级应按"已有栈 vs 零调用点"给，而不是按通用口碑给。

## 为什么

文件级命中只回答"这个名字出现在哪几个文件"，而 spec 的 `hiddenimports`、docs 的 CI 复盘、冒烟测试的 import 字符串都会命中同一个名字，它们描述的是"被讨论过"，不是"被调用过"。调用点 grep（`cv2\.` 这种带方法调用点的模式）才把"提及"与"使用"分开；选型建议一旦建立在提及数上，会把仓库根本没有的库说成"你已经在用"，或者把已经在用的栈说成"要不要考虑引入"。

## 边界

- 调用点零命中只足以支持"没有直接调用点"；通过其他库间接调用（如某个依赖内部用 cv2）看不到，需要再看依赖清单/`pip show`。
- 宽匹配的文件清单是**多个关键词的并集**，不能反推"某文件提到某个具体库"，只能说"这批文件里有这类名字"。

## 证据（本会话切片，命令 ↔ 结果逐字）

用户问题是 OpenCV vs OpenGL 的学习价值。两级 grep 结果：

```
$ rg -l --no-messages -i "cv2|opencv|OpenGL|pyqtgraph|vispy|matplotlib" -g '!*.bin' -g '!node_modules' .
  ↳ ./mmwave_pointcloud_viewer.spec ./docs/CICD.md ./tests/test_doa_stage_smoke.py ./tools/mmwave_pointcloud_viewer.py

$ rg -n "cv2\.|opencv" -g '!*.bin' . | head -20; echo "=== req ==="; cat requirements-test.txt
  ↳ === req === # Python packages that tools/check.sh (pytest) needs. CI installs this file when they are missing. pytest nu…
```

第二级在整个仓库（排除 `*.bin`）对 `cv2\.|opencv` **零命中**——输出直接跳到 `=== req ===`，测试依赖清单里也看不到 opencv；而一级宽匹配只落在 4 个文件：`tools/mmwave_pointcloud_viewer.py`、`mmwave_pointcloud_viewer.spec`、`docs/CICD.md`、`tests/test_doa_stage_smoke.py`。即：pyqtgraph/OpenGL 的痕迹集中在运行代码 + 打包 spec + 文档/测试，OpenCV 连一处调用点都没有。（spec 里那批 `OpenGL.platform.*` hiddenimports 只出现在末条 assistant 的叙述里；切片中针对 spec 的那条 rg 只回显了 `docs/CICD.md:94` 一行，故按叙述级别看待。）会话据此把答案落到"补强已有 GL 栈"而不是"另学 OpenCV"。
