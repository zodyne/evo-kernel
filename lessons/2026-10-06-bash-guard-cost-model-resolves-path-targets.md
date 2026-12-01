---
id: bash-guard-cost-model-resolves-path-targets
type: lesson
status: candidate
scope: global
domain: pi-harness
tags: [pi, bash-guard, grep, rg, cross-repo, cost-control]
triggers:
  - "在 pi 里用 grep -r 扫仓内相对路径（如 profiles/），却被 bash-guard 拦并提示扫到了别的目录（失败信号）"
  - "参数是仓内相对路径，守卫却按解析后的目标（跨仓/外仓大目录）判代价"
  - "跨仓核对同一批文件时，grep -rn 在邻仓被『递归扫描代价失控』拦下"
  - "grep -r 被拦后想换工具，不确定 rg 会不会同样被拦"
  - "要按关键词扫外仓/大目录，但不清楚该先收窄到哪些子目录"
created: 2026-10-06
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3e5-15b2-7475-af70-368d44d89875
last_verified: 2026-10-06
superseded_by: null
schema_version: 1
related: [2026-09-16-bash-guard-blocks-pathless-recursive-scan, bash-guard-block-skips-whole-command, algommw-header-locate-by-symbol-grep]
---

# bash-guard 按「解析后的目标路径」判代价：项目内相对路径解析进兄弟仓，`grep -r` 一样被拦，`rg` 同路径放行

**主张**：bash-guard 的代价判定看的是**路径解析后的目标**，不是参数文本。因此即使 cwd 在项目内、参数写的是相对路径（如 `profiles/`），只要它解析后落在兄弟仓/大目录上，`grep -r` 仍会被「递归扫描代价失控」拦下——拦截文案会直接点名解析后的外部路径。同一批路径改用 `rg`（可显式列子目录、加 `--glob` 排除）即放行并拿到命中。

**为什么**：容易误以为「相对路径 + 项目 cwd」是安全区（已有条目 `2026-09-16-bash-guard-blocks-pathless-recursive-scan` 的补记也说项目 cwd 放行）。本例证伪了这个外推：`algommw-plus/profiles/` 解析到了 `/Users/zodyne/Dev/algommw/profiles/`，守卫按后者的大目录判代价。被拦后若换路径重猜，会继续撞同一堵墙；正确的分流动作是换 `rg` 并收窄扫描面。

**证据**（会话切片，命令 ↔ 结果逐字）：

- cwd 在项目内、参数是相对路径，仍被拦：
  `cd /Users/zodyne/Dev/algommw-plus && grep -rn "ExtMaxVel\|extMaxVel\|ext_max_vel" profiles/ core/ python 2>/dev/null | grep -v '\.cache'`
  ↳ `✗ bash-guard 拦截：递归扫描代价失控 —— grep/find 扫 /Users/zodyne/Dev/algommw/profiles/（大目录 ~/Dev）。实测口径：~/Dev = 48.8 GB / 142,099 文件（42…`
  注意参数写的是 `profiles/`，拦截文案点名的却是 `/Users/zodyne/Dev/algommw/profiles/`——即这个仓内相对路径解析后落在兄弟仓。
- 外仓绝对路径同样被拦：
  `cd /Users/zodyne/Dev/algommw-plus && grep -rn "bExtMaxVel" core/ /Users/zodyne/Dev/algommw/python 2>/dev/null | grep -v '\.cache' | head -20`
  ↳ `✗ bash-guard 拦截：递归扫描代价失控 —— grep/find 扫 /Users/zodyne/Dev/algommw/python（大目录 ~/Dev）。…`
- 同一批路径改用 `rg` 就过，且命中：
  `cd /Users/zodyne/Dev/algommw-plus && ls profiles && rg -n "ExtMaxVel|ext_max_vel|extMaxVel" profiles/ core/include core/src 2>/dev/null | head -20`
  ↳ `afm761_ddm sr61_tdm core/src/dpu/doa/dml.c:88:        if( ( pxCfg->xMultiPeak.bEnable != 0U ) || ( pxCfg->bExtMaxVel != …`
- 外仓也可用 `rg` + `--glob` 放行：
  `rg -n "bExtMaxVel|ExtMaxVel" /Users/zodyne/Dev/algommw/python --glob '!**/__pycache__/**' 2>/dev/null | head -20`
  ↳ `/Users/zodyne/Dev/algommw/python/core_bind/dtypes.py:289:        ("bExtMaxVel", ctypes.c_uint8), …`

**边界 / 反例**：

- 只有这一组前后观测：拦截原因「按解析后目标判代价」是由拦截文案里的路径与参数路径不一致推出的，守卫源码没看，软链还是别的解析方式未直接证实。
- `rg` 放行不等于免除代价：真去扫巨目录 `rg` 同样要跑满时间，守卫只是不拦它；本条给的是「被拦后的可用替代」，不是「rg 可以随便扫全盘」。
- 与 `2026-09-16-bash-guard-blocks-pathless-recursive-scan` 的分工：那条讲无路径/家目录 cwd 的判定与静态分析 cwd；本条讲**项目 cwd + 解析后跨仓的相对路径**这一档，是它的边界外案例。
- 收尾的 `2>/dev/null` 会同时吞掉「目录不存在/权限错」；被拦时先看拦截文案拿到的是工具报错还是零命中，别把被拦当成「没有这个关键词」。

**失败信号**：

- `grep -r` 的拦截文案里出现的路径不是你参数里写的那个（说明发生了跨仓解析）。
- 换了个相对路径前缀重试同一条 `grep -r`，仍被同一句「递归扫描代价失控」拦下。
- 跨仓审计里只在一边仓拿得到 `grep -rn` 结果，另一边一直是拦截图或空输出。
