---
id: ambiguous-mirror-firmware-vs-container
type: bullet
status: validated
scope: global
domain: workflow
tags: [多义词, 需求对齐, 固件, 容器, afm761]
triggers:
  - "用户说「镜像发布 / 出镜像」，项目里同时有固件镜像与容器镜像"
  - "准备给构建系统加发布能力，但没确认发布物是什么"
  - "按容器镜像理解后做了一整套 tag/save/push，被纠正"
  - "需求里的名词在项目里有两个域（嵌入式 / 容器化）"
created: 2026-10-12
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: capture-2026-10-12-02-32-34-993-uy8b
last_verified: 2026-10-12
superseded_by: null
schema_version: 1
related: []
---

# 跨工具域工程里的「镜像」要先对齐指代：固件烧写镜像 vs 容器构建镜像，判错会白做一整轮

跨工具域工程里的多义词要先对齐指代再动手：'镜像'在嵌入式雷达工程里指固件烧写镜像（appimage），在容器化构建里指构建环境镜像。afm761 实测——用户说'镜像发布'，我按容器镜像理解并实现了 docker tag/save/push 一整套，实际要的是固件镜像+交付包，白做一轮还被纠正。判据：该词所在上下文的主语如果是'固件/产品/烧写'，就是产物镜像；如果是'构建/工具链/环境'，才是容器镜像。给构建系统加发布能力前先问清'发布物是什么、给谁、怎么用'。
