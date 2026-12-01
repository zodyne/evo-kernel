---
id: ccm-afm761-preset-from-bin-not-dirname
type: lesson
status: candidate
scope: global
domain: radar-data-io
tags: [ccm, afm761, preset, preset_for_bin, capture-directory]
triggers:
  - "加载 ~/Desktop 下按场景命名的采集目录（人来回走 / 角反_三个并列 / 角反_两个横排），想按目录名挑预设"
  - "打开 CCM/AFM761 实测 .bin 前要确认该用哪个预设，手上只有目录名（失败信号：凭目录名或录制日期猜预设）"
  - "python3 -m ccm gui <文件> 没带 --preset，担心数据按错预设解析"
  - "要批量确认某批 .bin 的预设归属，想要 文件 -> 预设 的映射"
  - "想用 ccm.io.afm761.preset_for_bin 做预设识别"
created: 2026-10-29
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:344af51b-9b36-4e90-bc4c-91af54d369ed
last_verified: 2026-10-29
superseded_by: null
schema_version: 1
related: [ccm-preset-scene-numbers-authoritative-in-tests, ccm-data-dir-gitignored-calibration-metadata]
---

# 采集目录名是场景不是预设名：预设用 `preset_for_bin(<.bin>)` 从文件内容识别，开 GUI 不必手写 `--preset`

**主张**：`~/Desktop/20261027_楼下角反采数/` 下的目录名（`人来回走`、`角反_三个并列`、`角反_两个横排`，含子目录 `20/`、`同距/`）
是**采集场景**描述，与预设名没有对应关系；预设归属由 `ccm.io.afm761.preset_for_bin(<.bin 路径>)` 从文件内容判定（本次抽查的一组 `人来回走/CCM_2026-10-27-15-01-*.bin` 全部 → `afm761-ccm`）。
所以打开实测数据只需要给 `.bin` 路径（`python3 -m ccm gui <文件>`），不要按目录名或录制时间去猜 `--preset`。

**为什么**：`Afm761Source` 里有 `inferred_preset` 字段，注释写明"`open_bin` 自动识别出预设时的预设名"（`ccm/io/afm761.py:140`），
即预设识别发生在解析文件时、随数据走；目录名只承载"这批数据拍了什么"，承担不了预设这个语义。
按目录名挑预设会把"场景标签"当成"采集参数标签"，是最像合理、实际无依据的一步。

**证据（会话 344af51b，命令 ↔ 结果）**
- `cd /Users/zodyne/Dev/ccm && python3 -c "import sys, glob, os; from ccm.io.afm761 import preset_for_bin; files = sorted(glob.glob(os.path.expanduser('~/Desktop/...')))..."`
  → `人来回走/CCM_2026-10-27-15-01-10_29.bin -> afm761-ccm`、`人来回走/CCM_2026-10-27-15-01-17_30.bin -> afm761-ccm`（切片在此截断）
- 场景目录名由 `ls -la ~/Desktop/20261027_楼下角反采数/` 给出：`人来回走`、`角反_三个并列`、`角反_两个横排`——均不出现在 `preset_for_bin` 的返回值里。
- 随后 5 次启动均只给路径、不带 `--preset`：`python3 -m ccm gui '/Users/zodyne/Desktop/20261027_楼下角反采数/角反_三个并列/CCM_2026-10-27-14-47-55_20.bin'`（另 4 条同形，分别指向 `角反_两个横排`、`角反_两个横排/20`、`角反_两个横排/同距`、`人来回走`），
  每条结果都是 `Command running in background with ID: …`，之后 `ps -axo pid,ppid,rss,etime,command | grep -i 'ccm gui' | grep -v '/bin/zsh'` 看到存活的 python 进程（`RSS 318432`、`etime 00:19`）。

**边界 / 反例**
- 切片里 `preset_for_bin` 的映射只完整显示了 `人来回走` 组的 2 个文件（其余行被截断），**不能据此断言另外三个目录也是 `afm761-ccm`**；要下这个结论必须自己把全部文件跑一遍。
- "预设用对了"在本会话只到"带路径启动 → 进程存活"这一级：切片没有 `inferred_preset` 的实际取值打印，也没有逐帧数值核对。数据若被按错预设解析，窗口照样能起来。
- `afm761-ccm` 这个名只对应本批采集的波形/参数组合；换批次（例如 DDMA 组）预期会识别成别的预设，不要把 `afm761-ccm` 当所有 CCM 数据的默认值。
- 预设识别是**读文件内容**的启发式：文件被截断或跨批次拼接时，识别结果本身也可能不可信（先按 `ccm-afm761-split-bin-integrity-flags` 验证切分完整性）。

**失败信号**：按目录名（或"这批复用了上批参数"的记忆）给 `--preset`；或者看到 `python3 -m ccm gui <file>` 不带 `--preset` 就担心解析错，反而手工补一个猜的预设。
