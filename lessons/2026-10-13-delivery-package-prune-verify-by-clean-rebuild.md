---
id: delivery-package-prune-verify-by-clean-rebuild
type: lesson
status: candidate
scope: global
domain: build-verification
tags: [delivery-package, prune, build-verification, artifact-hash, ti-mmwave]
triggers:
  - "交付包/发布包要裁剪，准备把构建日志里没出现的文件删掉以缩小体积"
  - "静态引用分析报告『未引用 N 个文件』，想据此删除或不再拷贝这些文件"
  - "裁剪后的包编译报某个头文件 file not found（失败信号）"
  - "要判断精简包是否仍完整：能不能只看引用分析或构建成功记录"
created: 2026-10-13
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:833170dc-c3d8-4eb3-9730-c3cbf28da273
last_verified: 2026-10-13
superseded_by: null
schema_version: 1
related: [remove-redundant-pointcloud-stage-only-after-byte-regression]
---

# 交付包裁剪的验收判据是「干净重建 + 产物哈希不变」，不是引用分析

## 主张（一句话）

按静态引用分析删掉交付包中「未被引用」的文件会导致构建断裂——本会话把包中 57/145 个未命中构建引用的文件删掉后，编译在 `mss/mss_main.c:761` 报 `fatal error: 'mss/enet_stream.h' file not found`（rc=2）；只有保守裁剪集（B）通过（rc=0）且产出的 appimage 哈希与基线逐字节一致。引用分析只能当候选筛选，裁剪必须用干净重建 + 产物与基线 hash 相等来验收。

## 为什么

引用分析（从构建日志/makefile 反查文件）看不到条件编译、`#include` 间接依赖和「不参与链接但编译需要」的头文件；没被编译命令点名 ≠ 不会被 include。删掉后报错落在深层源文件的一行 include 上，看起来像源码问题，实际是打包缺文件。

## 证据（切片命令 ↔ 结果）

- 静态分析给出的「可删候选」：`package files (excl. build/out/debug): 145   referenced by the build: 88   not referenced: 57`。
- 裁剪对照实验：激进集 A 与保守集 B 分别重建 → `A2 rc=0   A rc=2   B rc=0   A appimage: shasum: …   B appimage: bba0320dee…`（B 的产物与基线同 hash）。
- A 失败原因：`12:mss/mss_main.c:761:10: fatal error: 'mss/enet_stream.h' file not found`、`15:1 error generated`、`17:gmake: *** [build/obj…`。
- 最终交付包（裁剪后）：`== files: 110  size: 8824 KB  zip: 2808 KB …`；基线哈希此前记录为 `rc=0 … bba0320dee978e2c`。

## 边界 / 反例

- 若包里本就没有未引用文件，或存在脚本列出全部真实依赖，本条不适用。
- 「产物 hash 相同」要求构建可复现；若产物含时间戳/绝对路径，改用符号表、段表等分层等价证据。
- 裁剪要在副本上做（本会话是在 scratchpad 的 prune/A、B 上对照），不要直接对交付目录原地删。
