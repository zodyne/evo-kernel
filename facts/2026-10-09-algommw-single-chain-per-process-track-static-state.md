---
id: algommw-single-chain-per-process-track-static-state
type: fact
status: validated
scope: project:algommw
domain: concurrency
tags: [algommw, chain, track, file-static, session-lifecycle]
triggers:
  - "想在一个进程里同时跑两条 algommw 链 / 两个 ChainSession（双板对照、同时回放）"
  - "设计多板或多会话 UI，打算把两个 ChainSession 放进同一进程"
  - "换板/重载后旧航迹被清空或两条链串数据（失败信号：共享的 file-static 跟踪池）"
  - "改 python/radar_viz/session.py 的会话生命周期，先确认进程级约束"
  - "问 algommw 为什么必须停旧链/旧线程才能起新链"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3cc-9395-7184-a4b7-4bc91262d090
last_verified: 2026-10-09
superseded_by: null
schema_version: 1
related: [board-reload-stop-old-thread-first, background-thread-exception-must-surface]
---

# algommw 单进程只能有一条链：track.c 的跟踪状态是 file-static

**主张**：legacy algommw 的会话生命周期模块 `python/radar_viz/session.py` 在其模块 docstring 里写明：**一个进程只能跑一条链**——根因是 `track.c` 的跟踪状态（`xPool` / `ulNextId`）是 file-static。也就是说这份跟踪池是进程级单例、不是每条链一份：同一进程里的第二个 `ChainSession` 会与第一个共享它。要跑两条链（双板、对照回放）只能开两个进程；进程内换板/换采集目录也必须走「停旧链再起新链」的次序。

**为什么**：把 file-static 状态误当作可实例化的对象，会让「两条链并存」的 UI/管线设计在共享池上互相踩；而进程内换板之所以必须先停旧线程并 join，根因也在这份进程级共享状态，不只是线程竞态（线程次序那一半见 related 的 `board-reload-stop-old-thread-first`）。

**证据（切片命令 ↔ 结果，逐字）**：
- `$ cd /Users/zodyne/Dev/algommw/python/radar_viz && sed -n '1,20p' session.py` ↳
  `"""会话生命周期 —— 换板(profile)与换采集目录的唯一入口。`
  `**一个进程只能跑一条链**:`track.c` 的跟踪状态是 file-static(`xPool`/`ulNextId`), 两个 ChainSession 同`
  （切片在 120 字处截断，后半句未取证）

**边界 / 反例**：
- 本条是**源码自述**的约束：命令+结果取证到 docstring 原文（`verified_by: command`），但没有逐行读 `track.c` 复核 static 声明本身；正式引用前可在 `core/src/.../track.c` grep `static` 复验。
- 约束所属仓库是 legacy `algommw`；algommw-plus 是否继承同一跟踪单例，切片没有任何命令取证，不得直接套用。
- 只断言「状态是进程级」与「一个进程只能跑一条链」；两条链并存时的具体失败形态（航迹清零、串数据等）未在切片中实测，不要写成已验证的故障现象。
