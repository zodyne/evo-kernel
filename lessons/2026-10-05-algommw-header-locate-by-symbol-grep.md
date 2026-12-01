---
id: algommw-header-locate-by-symbol-grep
type: lesson
status: candidate
scope: project:algommw-plus
domain: codebase-map
tags: [algommw-plus, algommw, header, grep, symbol-lookup, conformance-audit]
triggers:
  - "在 algommw / algommw-plus 里找结构体或函数定义（DoaMusicCtx_t、DoaDmlCtx_t、bDoaFovAccept 等）"
  - "sed/less 一个按 .c 同目录猜的 .h 路径，报 No such file or directory（失败信号）"
  - "符合性审计要先读头文件里的结构体字段/函数签名，不确定头文件在 core/src 还是 core/include"
  - "同一模块下 geom.h/snap.h 在 core/src/dpu/doa/、music.h/dml.h 在 core/include/core/dpu/doa/（按一个惯例批量猜路径会漏一侧）"
  - "旧仓 algommw 的头文件不在 core/src/dpu/doa/ 下，且递归 find 大目录被 bash-guard 拦（失败信号：无法靠 find 兜底）"
created: 2026-10-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3e7-ba59-7475-af70-36a38a651bfe
last_verified: 2026-10-05
superseded_by: null
schema_version: 1
related: [diff-scope-subdir-filter-hides-sibling-changes, algommw-waveform-config-struct-location, docs-code-path-refs-existence-scan]
---

# 头文件不在实现同目录：定位定义用符号 grep，别按路径惯例猜

**主张**：algommw-plus 的同一模块头文件会**同时**分布在两处——部分 `.h` 在实现目录（`core/src/dpu/doa/snap.h`、`geom.h`），部分在 include 树（`core/include/core/dpu/doa/music.h`、`dml.h`）。因此"按 `.c` 同目录找 `.h`"的惯例会直接 ENOENT；要读某个符号的字段/签名，正确动作是先 `grep -rn "符号" --include=*.h --include=*.c .` 拿到定义文件+行号再读，而不是用文件名猜目录。旧仓 `../algommw` 的头文件同样不在 `core/src/dpu/doa/` 下，且递归 `find` 大目录会被 bash-guard 拦，没有"先扫盘找文件"这条兜底路。

**为什么**：路径是猜的，符号是查的——同一仓里两种布局并存时，任何"头文件都在 X 目录"的假设只对一半文件成立，猜错一次就浪费一轮命令（本次连猜两处都失败）。而按符号反查不依赖布局假设，一次命中定义文件与行号，顺带拿到结构体/API 的上下文。

**证据（本会话切片，命令 ↔ 结果逐字）**：

- 新仓源码目录里 `.h` 与 `.c` 混放：`ls core/src/dpu/doa/` → `beam.c cfg.c CMakeLists.txt dml.c geom.c geom.h music.c snap.c snap.h`。
- 按同目录猜新仓头文件 → 失败：`sed -n '1,60p' core/src/dpu/doa/music.h 2>/dev/null; … sed -n '1,60p' core/src/dpu/doa/dml.h` → `✗ === dml.h ===   Command exited with code 1`（`music.h` 无输出，`dml.h` 报错——两者都不在 `core/src/dpu/doa/`）。
- 按同目录猜旧仓头文件 → 失败：`sed -n '1,40p' ../algommw/core/src/dpu/doa/music.h; …` → `✗ sed: ../algommw/core/src/dpu/doa/music.h: No such file or directory`（`dml.h` 同）。
- 改按符号反查 → 一次命中：`grep -rn "DoaMusicCtx_t" --include=*.h --include=*.c --include=*.hpp --include=*.cpp . | grep -v '\.git'` → `./core/include/core/dpu/doa/music.h:22:} DoaMusicCtx_t; ./core/include/core/dpu/doa/music.h:24:eStatus eDoaMusicInit( Do…`；随后 `grep -n "DoaMusicCtx_t\|DoaDmlCtx_t" -B6 core/include/core/dpu/doa/music.h core/include/core/dpu/doa/dml.h` 直接拿到两个头的上下文。
- 对照：`snap.h` 恰恰就在实现目录，`sed -n '1,60p' core/src/dpu/doa/snap.h` → `#ifndef DPU_DOA_SNAP_H`（证明"两处并存"而非"头文件都在 include/"）。
- 兜底路也不通：`find ../algommw -name "music.h" …` → `✗ bash-guard 拦截：递归扫描代价失控 —— grep/find 扫 ../algommw（大目录 ~/Dev）`（详见 related `2026-09-16-bash-guard-blocks-pathless-recursive-scan`）。

**边界 / 反例**：

- 本条只覆盖"定位定义文件"这一步；旧仓头文件的**实际位置本次未测出**（`find` 被 bash-guard 拦），去旧仓读头前要另找路径或限定扫描范围，别把"新仓在 core/include"直接外推到旧仓。
- `grep -rn` 命中行不都是定义（可能有 extern 声明、注释提及），要按行内容判断拿到的是否为定义；本会话命中 `} DoaMusicCtx_t;` 属定义行。

**失败信号（未来命中即该想起本条）**：

- 命令里出现按模块目录猜的头文件路径（`core/src/<module>/xxx.h`）且报 No such file or directory。
- 准备"先 find 全仓/邻仓找这个头文件"——大目录下会被 bash-guard 拦，直接改用符号 grep 更快。
