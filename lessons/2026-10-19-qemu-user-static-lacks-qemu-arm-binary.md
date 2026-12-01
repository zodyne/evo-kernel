---
id: qemu-user-static-lacks-qemu-arm-binary
type: lesson
status: candidate
scope: global
domain: linux-packaging
tags: [qemu, qemu-user, qemu-user-static, ubuntu, deb, extraction, cross-arch]
triggers:
  - "从 Ubuntu deb 里提取 qemu-arm 给 CI 用，tar 报 Not found in archive"
  - "qemu-user-static 包解出来只有 qemu-arm-static 符号链接"
  - "要在 x86 runner 里跑 ARM 二进制，缺 qemu-arm"
  - "离线安装 qemu-user / qemu-user-static"
  - "解包 data.tar.zst 前想确认里面到底有哪些路径"
created: 2026-10-19
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:3354e129-397a-4ebc-a9fb-2fcb6f477090
last_verified: 2026-10-19
superseded_by: null
schema_version: 1
---

# qemu-arm-static 可能只是指向 qemu-arm 的符号链接：解包前先看清单，qemu-arm 本体在 qemu-user 包

## 主张

本会话从 Ubuntu deb 提取 qemu-arm 时，`tar -xf data.tar.zst ./usr/bin/qemu-arm` 报 `Not found in archive`；`tar -tvf` 只看到 `./usr/bin/qemu-arm-static -> qemu-arm` 这个符号链接。换 `qemu-user_6.2+dfsg-2ubuntu6.27_amd64.deb` 后，在 `usr/bin/qemu-arm` 拿到 static-pie ELF。也就是说，`qemu-arm-static` 这个名字可能只是符号链接，不能假设它所在 deb 里一定有 `qemu-arm` 本体；先列清单，再决定从 `qemu-user` 取。

## 为什么

`qemu-user-static` / `qemu-user` 的打包分工并不保证“static 名字所在包就带实体二进制”：本会话看到的清单里 `qemu-arm-static` 指向 `qemu-arm`，而该归档里没有 `qemu-arm`；只按名字猜路径会解出空目录。符号链接单独存在时也无法执行，因为它指向的目标没被解出来。`qemu-user` 包里才有 `usr/bin/qemu-arm` 本体。

## 证据（会话切片命令 ↔ 结果）

- 直接提取失败：
  `tar -xf data.tar.zst ./usr/bin/qemu-arm` → `tar: ./usr/bin/qemu-arm: Not found in archive`，随后 `ls: usr/bin/qemu-arm: No such file`。
- 列清单看到的是符号链接：
  `lrwxrwxrwx 0 root root 0 Aug 26 2025 ./usr/bin/qemu-arm-static -> qemu-arm`。
- 换 `qemu-user` 包后拿到本体：
  `qemu-user.deb 17187854`，`qu/usr/bin/qemu-arm: ELF 64-bit LSB pie executable, x86-64, version 1 (GNU/Linux), static-pie ...`。

## 边界 / 反例

- 不同 Ubuntu 版本/镜像的包内容会变；以 `tar -tvf`/`dpkg-deb -c` 的实际清单为准，不要背路径。
- `qemu-user-static` 在有些发行版/版本里可能是实体二进制；这条只针对本会话看到的 Ubuntu 打包形态。
- 解出来的 `qemu-arm` 是 x86-64 主机上的跨架构模拟器，不是 ARM 二进制；`file` 显示 x86-64 是正常的。
- 如果只需要 `qemu-arm-static` 这个名字，仍要确认它指向的目标在同一目录；单独拷符号链接没用。
