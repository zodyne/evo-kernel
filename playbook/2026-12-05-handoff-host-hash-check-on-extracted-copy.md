---
id: handoff-host-hash-check-on-extracted-copy
type: lesson
status: validated
scope: project:afm761
domain: build-verification
tags: [handoff, sha256, sidecar, tar, worktree, waveform, verify]
triggers:
  - "拿 sidecar 里的 host 文件清单去核对交付包 host-rNX.tar，报 `MISSING` / `MISMATCH`（失败信号：怀疑交付包损坏或漏打）"
  - "把 handoff 的自检脚本直接在开发工作树里跑，得到 1 missing 1 mismatch"
  - "要判一份 handoff 的 host 文件是否齐、是否被本地未提交改动污染"
  - "看到 `include/afm761_waveform.h` 的 hash 与 sidecar 对不上"
created: 2026-12-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24447-00b0-7323-acd3-99f3af7791a5
last_verified: 2026-12-05
superseded_by: null
schema_version: 1
related: [replay-corpus-sha256-cross-host-case, manifest-generation-must-exclude-gitignored-cache, board-replay-completion-needs-manifest-and-nonzero-artifacts]
---

# handoff 的 host 文件 hash 自检要跑在**解包副本**上；跑在源工作树上必得假 missing/mismatch

## 主张

拿 sidecar 的 host 文件清单（sha256 逐文件）去核对交付包时，必须在 `tar -xf host-rNX.tar -C <干净目录>` 出来的副本上跑，或直接在目标机的解包目录里跑。在开发工作树上跑会稳定得到 `1 missing + 1 mismatch`：`mss/mss_autogen.mk` 是构建期生成物（源树里没有），`include/afm761_waveform.h` 按设计在源树里恒为波形 0 —— 该文件头注释原话是「`0 保留工作树原波形；1～5 为具名波形，构建脚本只在暂存副本中选择`」。这两个差异**不代表 handoff 损坏**。

## 为什么

handoff 的字节是"打包那一刻的暂存副本"，源工作树是"下一次编辑的现场"，两者按定义就不该逐字节相同；再加上工作树里本来就有未提交改动（本会话 `git status --short` 有多条 `M docs/...`，`worktree-r22.patch` 与本地 `git diff` 的文件集也不一致）。用工作树当基线，会把"预期差异"报成验包失败，然后去重打 tar、去怀疑传输——而真正该问的是"解包出来的树是否与 sidecar 一致"。

## 证据（切片命令 ↔ 结果，逐字）

- 在工作树上核对 → `↳ checked 167 missing 1 mismatch 1 MISSING mss/mss_autogen.mk MISMATCH ('include/afm761_waveform.h', '52f4aaa93d56', '0bbe…`。
- 该文件的预期差异有据可查：`head -40 include/afm761_waveform.h` → `/* 0 保留工作树原波形；1～5 为具名波形，构建脚本只在暂存副本中选择。 */`。
- 解包到干净目录：`rm -rf /tmp/h22 && mkdir -p /tmp/h22 && tar -xf out/adc_replay/hardware-handoff-r22/host-r22.tar -C /tmp/h22` → `--- dss --- --- include ---`（解包成功，含 dss/ 与 include/）。
- 解包副本上自检通过：`PYTHONPATH=tools python3.14 -X utf8 -c "… from adc_replay.board_probes import verify_host_sources as v; v({…})"` → `↳ OK`。
- 目标机侧同样通过：`R=replay-r22-… ssh afm761-win "… python -m tarfile -e host-r22.tar . … && set PYTHONPATH=tools && python -X utf8 -c …verify_host_sources…"` → `↳ OK`；随后 `python -X utf8 -c "from adc_replay.pcr import reconstruct …"` → `↳ 14301 {'packets': 14301, 'crc_bad': 0, 'no_tlv23': 0, 'resets': 0, 'truncated': 0}`（同一份 recording 在本地也是这组数）。
- 包本身没坏的另一道闸：`cd out/adc_replay/hardware-handoff-r22 && shasum -a 256 -c SHA256SUMS` → `↳ fast-replay/…appimage: OK  fast-replay/replay-build.json: O…`。

## 边界 / 反例

- 别把这条读成"MISSING 可以忽略"：本例两个差异各有明确解释；**第三个**差异就必须当真查。判据是"能否在解包副本上复现"，不是"看起来像打包噪音"。
- 只在解包副本上跑也要求副本干净：`tar -xf` 到已有目录会叠加旧文件，用 `rm -rf` + 新建（本例 `/tmp/h22`）。
- `verify_host_sources` 与手写 hash 遍历不是同一层检查：前者看 sidecar/hello 一致性，后者是逐文件字节对账；两条都要，但各自只回答自己的问题。
- 本条的"源树必然差"只对 `afm761_waveform.h`（波形 0 保留）与构建期生成物成立；其它文件在源树与 handoff 不一致就是真漂移。
