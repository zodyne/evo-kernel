---
id: rsync-carrying-object-files-skips-rebuild
type: bullet
status: validated
scope: global
domain: build-system
tags: [make, rsync, 增量构建, 假绿]
triggers:
  - "拷源码到临时目录再 make，编出来的库版本号没变"
  - "验证改动是否进了二进制（失败信号：只看 make 退出码 0）"
  - "排查「改了代码但产物没变」"
  - "用 rsync 复制带构建产物的源码树"
created: 2026-10-23
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: capture-2026-10-23-02-41-01-158-dk7m
last_verified: 2026-10-23
superseded_by: null
schema_version: 1
related: []
---

# rsync -a 把 .o 连同旧 mtime 拷进临时目录，make 认为已是最新 → 只重新链接，产物还是旧版本号

用 rsync -a 把带构建产物的源码目录拷到临时目录再 make：旧的 .o 目标文件带着旧 mtime 过去，make 认为是最新的，只重新链接，编出来的库还是旧版本号(读回 0x1100 而不是改后的 0x1101)。验证改动是否进了二进制，拷贝时必须 --exclude '*.o'，并看 make 日志里有没有编译步骤。
