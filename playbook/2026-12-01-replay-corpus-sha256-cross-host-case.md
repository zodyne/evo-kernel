---
id: replay-corpus-sha256-cross-host-case
type: lesson
status: validated
scope: global
domain: build-verification
tags: [sha256, cross-host, windows, macos, replay, provenance]
triggers:
  - "把 .adcr / 采集语料拷到远端 Windows 跑回放，要比对本地与远端是不是同一份文件"
  - "macOS 上 shasum -a 256 输出小写、Windows 上 Get-FileHash -Algorithm SHA256 输出大写，直接 diff 对不上"
  - "回放结果要归因到某次代码改动，得先排除『两边喂的数据/镜像不是同一份』"
  - "config.json / replay-build.json 里有个 sidecar sha，想确认它指向的是哪个交付镜像"
created: 2026-12-01
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a230c4-69ed-71a5-b3b8-8ce44fc93286
last_verified: 2026-12-01
superseded_by: null
schema_version: 1
related: [build-migration-accept-byte-identical-artifact, validation-params-readable-from-artifact]
---

# 跨主机比对语料/镜像哈希：先统一大小写，再把 sidecar sha 对回交付包 SHA256SUMS

## 主张（一句话）

要在远端 Windows 上跑回放并让结果可比，先在两边各算一次语料 SHA-256 并确认相同（`shasum -a 256` 出小写，`Get-FileHash -Algorithm SHA256` 出**大写**，比较前统一大小写）；再用运行产物里的 `sidecar` sha 对回交付包的 `SHA256SUMS`，证明「这份数据 + 这个镜像」是同一组，才有资格把结果差异归因到代码改动。

## 为什么

跨主机回放的常见假差异来自「喂的不是同一份数据/镜像」，而不是算法。哈希是唯一能在两台不同 OS、不同路径、不同大小写文件系统之间机械对齐的判据；而 `sidecar` 把一次运行钉到具体镜像字节上（本次 sidecar 与交付包 SHA256SUMS 里那一行的值逐字相同），比 BUILD_INFO 里的 name/git 更硬——name 可带 `-dirty`、git 只是提交号，都不能证明板子上跑的镜像字节与交付包一致。

## 证据（切片命令 ↔ 结果）

- 本地：`shasum -a 256 out/adc_replay/g03/1113-2-300-420.adcr` → `94015d9fa6b222c54dbf170c579820dd99461e4a5f97e635b4787efd4a2796d1`。
- 远端：`powershell -NoProfile -Command "Get-FileHash C:\Users\lycan\Desktop\replay-20261201-143024\1113-2-300-420.adcr -Algorithm SHA256 | Sel…"` → `94015D9FA6B222C54DBF170C579820DD99461E4A5F97E635B4787EFD4A2796D1`（同值，仅大小写不同）。
- 镜像侧：`cat out/adc_replay/hardware-handoff-r10/SHA256SUMS` → `9608f80651353d41ad7a913fb374bcd8ea6169dd4fdc5b0c534fbd493602bb77  replay-l3c/afm761-fw-v1.3.0-42-ge175da2-dirty-sdk04070…`；同一轮的运行配置里读出 `sidecar 9608f80651353d41ad7a913fb374bcd…`（同值）——运行与交付镜像逐字节对应。

## 边界 / 反例

- 哈希相同只证明输入相同，不证明输出正确；它排除的是「输入漂移」这一类假差异，别当成验收通过。
- `Get-FileHash` 默认算法已是 SHA256，但显式写 `-Algorithm SHA256` 才能避免默认值随版本变化的歧义；比较时统一转小写（`tr A-F a-f` / `.ToLower()`）。
- 大文件在两台上分别算哈希有耗时成本；只在「要跨机比对结果」时才需要，单机重复跑不必每次重算。
- sidecar 对得上只说明镜像字节一致；若 config 里的 sidecar 缺失，则该轮运行无法自证来源，结论要降级。
