---
id: sha256-file-crlf-breaks-shasum-check
type: lesson
status: validated
scope: global
domain: build-verification
tags: [sha256, shasum, crlf, windows, release, checksum]
triggers:
  - "把 Windows 侧生成的 .sha256 文件拿到 macOS 上做 shasum -a 256 -c 校验"
  - "shasum 报 <artifact>: No such file or directory + WARNING: 1 listed file could not be read，但文件就在同一目录（失败信号）"
  - "校验从远端 Windows 取回的 EXE / zip 与发布清单是否一致"
  - "跨平台校验和文件带 CRLF，在 macOS 上按常规命令校验全部行失败"
  - "发布包收尾要给出『哈希对得上』的可复核结论"
created: 2026-12-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23793-f3dc-7040-bfb4-b8213e0bb6bd
last_verified: 2026-12-04
superseded_by: null
schema_version: 1
related: [replay-corpus-sha256-cross-host-case]
---

# `shasum -c` 校验 Windows 写的 `.sha256` 前先 `tr -d '\r'`，否则行尾 \r 会变成文件名的一部分

## 主张

从 Windows 取回的 `<artifact>.sha256` 是 CRLF 行尾；在 macOS 上直接 `shasum -a 256 -c <artifact>.sha256` 会把每行末尾的 `\r` 算进文件名，报 `shasum: <artifact>: No such file or directory` + `WARNING: 1 listed file could not be read`。同一目录下改成 `tr -d '\r' < <artifact>.sha256 | shasum -a 256 -c -` 就得到 `<artifact>: OK`。

## 为什么

`shasum -c` 按行解析"哈希 + 两个空格 + 文件名"，行尾 `\r` 不被当空白剥掉，于是它去找一个以 `\r` 结尾的文件名——在 POSIX 文件系统上必然不存在。错误信息里打印出来的名字看起来和真实文件名一模一样（`\r` 不可见），所以很容易误判成"文件没拷过来"而回去重拷。

## 证据（切片命令 ↔ 结果）

- 失败：`localdir="viewer/dist/$short"; remote="afm761-win:C:/Users/lycan/Desktop/AFM761-Viewer-Releases/$short"; mkdir -p "$localdir" …` ↳ `✗ shasum: mmwave_pointcloud_viewer.exe: No such file or directory shasum: WARNING: 1 listed file could not be read mmwave…`。
- 修法：`cd viewer/dist/80daf193e177 && tr -d '\r' < mmwave_pointcloud_viewer.exe.sha256 | shasum -a 256 -c -` ↳ `mmwave_pointcloud_viewer.exe: OK`。
- 同一命令顺带确认取回的是真产物：`file mmwave_pointcloud_viewer.exe` ↳ `PE32+ executable (GUI) x86-64, for MS Windows`。

## 边界 / 反例

- 只有"清单文件在当前目录、产物也在同一目录"时这个对比才成立；`tr` 不会替你把缺失的文件变出来，报错里若文件名明显不完整（截断/乱码）应先去查拷贝。
- 同一份清单在 Windows 侧校验通过，不代表拿到 POSIX 侧能直接 `-c`；本条实测范围只有 macOS 的 `shasum`（Windows 侧那一步未在切片里出现）。
- 哈希对得上只证明"取回的字节 = 清单声明的字节"，不证明这个产物是最新提交构建的；本次会话里它是靠另外的 `COMMIT=…` 行与目标机冒烟（`SMOKE_OK`）一起构成发布证据的。
- 如果清单里文件名带路径前缀（`dist\\x.exe`），`tr -d '\r'` 之后仍要 `cd` 到对应目录再 `-c`。

## 失败信号

- `shasum: <名字>: No such file or directory` 且紧跟 `WARNING: 1 listed file could not be read`，但 `ls -l <名字>` 明明存在。
- `shasum -c` 的失败行数与 `.sha256` 行数完全相同（不是部分失败）。
- 同一份清单 `tr -d '\r'` 之后立刻全部 OK（说明失败与哈希内容无关，只与行尾有关）。
