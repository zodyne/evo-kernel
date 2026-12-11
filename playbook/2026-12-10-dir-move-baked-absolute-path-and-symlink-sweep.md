---
id: dir-move-baked-absolute-path-and-symlink-sweep
type: lesson
status: validated
scope: global
domain: tooling
tags: [repo-move, absolute-path, clangd, symlink, broken-link, relocation]
triggers:
  - "把项目从 ~/Dev/<old> 搬到新根目录后，clangd 跳转/补全指向旧文件或找不到头文件"
  - "仓库里有手写 .clangd（或 compile_commands.json）带绝对 -I 路径"
  - "搬迁后要清理文档/脚本里指向旧根目录的绝对路径"
  - "旧目录已删除，但 rg 仍能搜到旧前缀绝对路径（失败信号）"
  - "搬迁收尾要证明没有断链，手上只有 git status 干净"
created: 2026-12-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a2597f-4d36-7783-858f-df13ad386c86
last_verified: 2026-12-10
superseded_by: null
schema_version: 1
related: [bulk-path-rewrite-overgeneralization-audit, claude-json-project-keys-are-paths, clangd-subproject-missing-compile-commands-failed-to-find]
---

# 搬仓库根目录后，`.clangd` 的 -I 等硬编码绝对路径仍指向旧树：按旧前缀 rg 出清单、逐条判断再改写

**主张**：目录搬家不会改文件内容，仓库里手工维护的绝对路径——`.clangd` 的 `-I`、文档里的旧仓路径、生成物 JSON——搬完仍指向旧树。收尾要用旧绝对前缀 `rg -l` 出完整清单，**逐条判断"旧根是否真的搬走"后再改**：本次据此改了 4 个 `.clangd`；同一批命中的 `radar-data/...` 默认数据目录在数据根仍在 `~/Dev/radar-data` 时应保留而不是替换。改完再对两棵树跑 `find -type l` + `[ -e ]` 扫断链。搬迁本身不会在 `git status` 里留下任何提示，这些引用只有主动扫描才暴露。

**为什么**：`.clangd` 是 clangd 在没有 `compile_commands.json` 时的兜底头文件路径来源；`-I/Users/zodyne/Dev/suc221-cfar/cfar/dist/include` 在 `suc221-cfar` 被并入新根后失效，clangd 会静默丢头文件路径，编译/测试都不会报这个错。同理，脚本默认目录与文档里的旧路径会在下次使用时才暴露，且失败信息通常指向"文件不存在"而不是"路径过期"。

**边界 / 反例**：
- 不能盲替换：本次命中里 `cfar/tools/cfar_compare/app.py:700` 的默认值是 `/Users/zodyne/Dev/radar-data/suc221/十字/100m十字预处理`（`~/Dev/radar-data` 未搬），替换它反而破坏脚本；规则要锚定旧根并逐条看（参见 `bulk-path-rewrite-overgeneralization-audit`）。
- 断链要分 pre-existing：`radar-data/suc221/desktop-SUC221 -> ~/Desktop/UCM221` 与 `matlab-toolkit` 是搬迁前就死的 Desktop 链接，删掉 2 条后复检才是 `links === OK`；不要把它们算成搬迁造成，也不要用它们否定搬迁。
- 存在性检查只证明路径"有东西"，不证明指向语义正确；被搬目录恰好仍是新树子路径时，要单独按"旧根 → 新子目录"映射核对。

**证据（切片命令 ↔ 结果）**：
- 旧前缀引用清单：`rg -l --hidden -g '!.git' -g '!data/**' -g '!build/**' …` → 首批命中含 `suc221-pointcloud-2.0/port/HANDOFF.md` 等。
- 具体命中：`cfar/.clangd:7: - "-I/Users/zodyne/Dev/suc221-cfar/cfar/dist/include"`（旧根，需改）；`cfar/tools/cfar_compare/app.py:700: data_dir or "/Users/zodyne/Dev/radar-data/suc221/十字/100m十字预处理"`（`radar-data` 未搬，保留）；`rg` 另命中 `doa/archive/generated/calibration_outputs/doa_calibration_summary.json`。
- 改写执行：`python3 - <<'PY' … files = ['cfar/.clangd', 'pointcloud/2.0/.clangd', 'pointcloud/pcf_bundle_v2/.clangd', …]` → `UPDATED cfar/.clangd`、`UPDATED pointcloud/2.0/.clangd`、`UPDATED pointcloud/pcf_bundle_v2/.clangd`、`UPDATED archive/firmware-ucm221-202602/.clangd`。
- 软链重指：`FIX /Users/zodyne/Dev/suc221/cfar/data/SUC221_raw_adc_20260812_145527  /Users/zodyne/Dev/radar-data/ucm221/raw_adc/20…`（新树内 data 链接指回数据根）。
- 断链扫描：`find . /Users/zodyne/Dev/radar-data/suc221 -type l … [ -e "$l" ] || …` → `BROKEN …/radar-data/suc221/desktop-SUC221 -> /Users/zodyne/Desktop/UCM221` 等；随后 `removed 2 pre-existing dead Desktop links`，复检 `radar-data/suc221 links === OK`。
