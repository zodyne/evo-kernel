---
id: claude-code-claim-credit-promo-code-in-binary
type: fact
status: validated
scope: global
domain: claude-code
tags: [claude-code, claim-credit, promo, binary-strings, forensics]
triggers:
  - "Claude Code 启动横幅出现 `You've been gifted a one-time $100 credit for cloud sessions · /claim-credit`"
  - "看到 /claim-credit 命令或一次性 credit 横幅，怀疑是钓鱼 / 第三方注入"
  - "要在客户端安装文件里核实某个横幅 / 命令是不是官方内置功能"
  - "排查 Claude Code 的 promo / credit 相关动作名与状态键"
created: 2026-09-24
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:e776faf6-6632-4b9c-9418-7a648ab32933
last_verified: 2026-09-24
superseded_by: null
schema_version: 1
related: [claude-code-workflow-subagent-internals]
---

# Claude Code 的 `claim-credit`（一次性 $100 cloud sessions 额度）是客户端内置的促销代码路径，可用二进制字符串核实

**主张**：`You've been gifted a one-time $100 credit for cloud sessions · /claim-credit` 这条横幅对应 Claude Code 客户端里一整套 `claim-credit` 促销代码：v2.1.281 安装文件里可直接 rg 到 `"claim-credit":"action"`（动作名）、`One-time credit`（文案）、`claimCreditsExhaustedNotice`（额度耗尽提示）、`claimPageLine`（领取页）、`promoStartupSeenCount` / `promoStartupLoginsSeen` / `promoStartupConfig` / `promoStartupLoginEnded`（promo 状态机键）与 `cinder_cove`（同一段配置里出现的标识）。横幅原文在 `~/.claude/cap2.txt` 留有截图记录。也就是说：这条横幅是客户端已有功能的下发提示，可用二进制字符串把它与第三方伪造区分开。

**为什么**：#promo 类横幅（送额度 + 一个此前没见过的 slash 命令）是钓鱼的高相似形态——文案里带「claim / credit / 一次性」等诱导词。取证时不能只看横幅长得像不像官方，而要回到安装文件确认该命令与状态机确实存在于发行版代码里；反过来，二进制里搜不到对应代码路径时也不能仅凭这点判假（见边界）。

**证据**（本会话切片，命令 ↔ 结果；二进制均为 `~/.local/share/claude/versions/2.1.281`）：

- 动作名：`rg -a -o -i '.{0,60}claim-credit.{0,400}' "$B" | head -8`
  ↳ ` claim-credit   ut:"action","low-priority":"action","limit-reset":"action","claim-credit":"action",import:"action","moc`
- 文案与相关提示：`rg -a -o -i '.{0,200}One-time credit.{0,300}' "$B" | head -10`
  ↳ ` One-time credit  c One-time credit    j [30],We=T[31],he=T[32];let Fe;if(T[33]!==d||T[34]!==P.cinder_cove)Fe=P.cinder`
  以及 `rg -a -o -i '.{0,120}claim.?credit.{0,180}' "$B"` ↳ 命中 `claim-credit` 后紧跟 `claimCreditsExhaustedNotice`。
- 领取页与 promo 状态键：`rg -a -o -i '.{0,150}claimPageLine.{0,350}' "$B" | head -12`
  ↳ ` claimPageLine    … var $kt="claim-credit",`；
  `rg -a -o -i '.{0,200}promoStartup.{0,300}' "$B" | head -10`
  ↳ ` promoStartupSeenCount  promoStartupLoginsSeen  promoStartupConfig  promoStartupLoginEnded …`
- 跨版本存在：`for V in 2.1.267 2.1.273 2.1.281; do … strings -a "$B" | grep -c -i -E "claim.?cred…"` ↳ `2.1.267: 2 2.1.273: 2 2.1.281: 5`。
- 横幅原文：`cat ~/.claude/cap2.txt` ↳ Claude Code v2.1.281 横幅（含被问的那句）。

**边界 / 反例**：

- 字符串存在只证明**客户端内置了这套代码/文案**，不证明本账号有资格、也不证明服务端此刻会下发——是否展示取决于账号/服务端状态（`promoStartup*` 键本身提示这套 promo 有开关与计数）。
- 版本锚定 v2.1.281（另测 2.1.267/2.1.273 命中数 2/2），升级后标识可能改名/移除，引用前按当前版本重跑 rg。
- `cinder_cove` 与 `promoStartup*` 的具体语义未从字符串确定，本条只主张它们在同一促销代码段里出现，不解释其取值含义。
- `~/.claude/history.jsonl` 里搜到该句只是**用户自己把横幅贴进来提问**的记录（`{"display":"You've been gifted…"}`），不是横幅存在的独立证据；独立的截图证据是 `~/.claude/cap2.txt`。

**失败信号（未来命中即该想起本条）**：遇到 `/claim-credit` 横幅先去找客服/搜索引擎而不是 rg 安装文件；或相反，把「字符串搜不到」直接当钓鱼证据（版本变了会假阴性）。
