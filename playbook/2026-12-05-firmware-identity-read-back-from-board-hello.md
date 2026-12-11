---
id: firmware-identity-read-back-from-board-hello
type: lesson
status: validated
scope: project:afm761
domain: build-verification
tags: [firmware, provenance, build_id, appimage, sha256, hello, handoff, acceptance]
triggers:
  - "要证明某轮板端 PASS 到底是哪一版固件跑出来的（失败信号：报告里只有一个版本名或 tag）"
  - "同一批验收任务里换过一次 appimage，两批结果要分开归因"
  - "板端 config.json 里有 hello 段，拿不准它和交付包 SHA256SUMS 是什么关系"
  - "交接时说『r21 全 PASS』，但说不清 r21 镜像的字节是哪一个"
created: 2026-12-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24447-00b0-7323-acd3-99f3af7791a5
last_verified: 2026-12-05
superseded_by: null
schema_version: 1
related: [replay-corpus-sha256-cross-host-case, board-replay-completion-needs-manifest-and-nonzero-artifacts, handoff-host-hash-check-on-extracted-copy]
---

# 固件身份以板端 `hello` 回读为准，逐 run 记 (build_id, appimage_sha256)

## 主张

一次板上跑完，凭 run 目录里 `config.json` 的 `hello` 段回读 `firmware`（`RPL1:…`）+ `appimage_sha256`，并逐 run 打印成 `(run, build_id, sha256)` 三元组，再与 handoff 目录 `SHA256SUMS` 里的 appimage 行逐字对齐。理由是：`-dirty` 版本名和 git 提交号都不能证明板子上跑的字节是哪一份；本轮 r21 的 4 次跑全部是 `RPL1:56224410144f55f | 9171f67c98c83d6e…`，r22 是 `RPL1:585c94f36673df1992ae339294e4265f5d6d1ab3bba1430ae2ad969d | 7121312f1436356786c…`——两批 PASS 若不带这组锚，事后无法回答"新固件到底有没有被测"。

## 为什么

板端 `hello` 是唯一"实际在跑的东西"的自述，而 sidecar / SHA256SUMS 只是"打算部署的东西"的声明，两者必须对上才算验过。这个仓库的工具链本身就把这条写死了：`tools/adc_replay/board_probes.py:64` 判 `sidecar.get("build_id") != hello["firmware"] or sidecar.get("profile") != hello["waveform"]` 即报错——即身份校验是"逐字相等"，不是"名字看着像"。本会话正是靠逐 run 汇总才发现 r21 与 r22 是两个不同的 appimage sha（9171f67c… vs 7121312f…），从而能把 r21 的 PASS 与 r22 的 PASS 分开归因。

## 证据（切片命令 ↔ 结果，逐字）

- 交付侧：`cat out/adc_replay/hardware-handoff-r22/SHA256SUMS` → `7121312f1436356786ce31affe5e69a22a7289f01fcf3815408d7563fb5156ba  fast-replay/afm761-fw-v1.3.0-49-g95407eb-dirty-sdk0407…appimage`；r21 侧 `cat SHA256SUMS && echo "=== verify ===" && shasum -a 256 -c SHA25…` → `9171f67c98c83d6e3e3230b38a2f650d1d74bd2794b1c4d7a2d351d0ed1eb5f3  fast-replay/…appimage`（`-c` 全 OK）。
- 板端回读：`python3.14 -X utf8 -c "…json.load(open('…/r22-pcr-m1/config.json'))…"` → `firmware RPL1:585c94f36673df1992ae339294e4265f5d6d1ab3bba1430ae2ad969d appimage_sha256 7121312f…`；同文件的 `hello` → `{"version": 1, "build_flags": 1, "waveform": "afmccmdual", "samples": 512, "rx": 4, "chirps": 768, …}`。
- 逐 run 汇总（本会话收尾那条命令）：`for r in ('r21-reacq','r21-fast-m1','r21-fast-m1-cap3','r21-fasti…` → `r21-reacq RPL1:56224410144f55f | 9171f67c98c83d6e  r21-fast-m1 RPL1:56224410144f55f | 9171f67c98c83d6e  r21-fast-m1-cap3 R…`。
- 校验逻辑在代码里：`grep -n "waveform\|def verify_host_sources" -A4 tools/adc_replay/board_probes.py` → `64: sidecar.get("build_id") != hello["firmware"] or sidecar.get("profile") != hello["waveform"] or 65- not…`。
- 反面证据（为什么不能只看名字）：两个 handoff 的 appimage **文件名完全相同**（同为 `afm761-fw-v1.3.0-49-g95407eb-dirty-sdk040702-afmccmdual-replay.appimage`），只有 sha 不同——用名字做判据会把 r22 的跑挂到 r21 名下。

## 边界 / 反例

- `hello` 只证明"哪个固件在跑"，不证明数据或结果正确；PASS 仍需独立判据（`pairinfo_cmp` / `compare`）。
- sidecar 与 `hello` 相等是必要条件，不是充分条件：本会话就出现过 `verify_host_sources` 在解包副本上 `OK`、而文件清单在源工作树上 `1 missing 1 mismatch` 的分叉（见 related `handoff-host-hash-check-on-extracted-copy`）。
- 三元组要**逐 run** 记，不能只记"这一批用了 r22"：同一批里重试（本会话 r21 的 `cap` 首次 `Write timeout` 后重跑）也各是一个 run。
- 若 run 目录里 `hello` 缺失（烧录后没握手就失败，如 `r21-fast-m1-cap` 只有 `failure.json`），该 run 必须标成"来源不可证"，不能用同批其它 run 的 sha 顶替。
