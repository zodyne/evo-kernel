---
id: replay-period-slack-hides-poll-deadline-margin
type: lesson
status: validated
scope: project:afm761-dev
domain: review-methodology
tags: [replay, poll-deadline, timing-review, production-caliber, frame-period, awr2e44p]
triggers:
  - "审查/验收『在当前帧周期内轮询到配对完成』这类自动判定逻辑"
  - "回放或慢放下判定全过，准备据此给生产帧周期下结论（失败信号）"
  - "回放的数据周期与生产不一致（如 125 ms vs 80 ms），却拿同一套阈值/超时比较"
  - "报告里出现『余量 2 ms』这类贴边结论，需要说明它在哪个周期/窗口下量出"
  - "评审配对/关帧的收尾窗口，要先对齐 poll deadline 常量与实测停止轮询时刻（失败信号：只报回放结果）"
created: 2026-12-03
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:01a23798-09db-7040-bfb4-b828930691c9
last_verified: 2026-12-03
superseded_by: null
schema_version: 1
related: [ab-compare-runtime-switch-same-binary, stamp-baseline-before-review]
---
# 慢回放的自动判定不能当生产帧周期的验收证据：余量必须按生产周期量

## 主张

当"配对/关帧是否成功"是靠**在当前帧周期内轮询**来判定时，回放或慢放（数据周期更长）下的自动判定通过**不等于**生产周期下通过。核对口径要落在三个数上：**生产帧周期、判定用的 poll deadline、实测停止轮询的时刻**——余量按生产周期算，不能按回放周期算；只报"回放自动判定通过"等于把口径偷换掉。

## 为什么

回放把数据周期拉长，等于给同一套轮询逻辑更长的窗口：在回放里"总能等到配对结果"是配置给的时间，不是算法在生产的硬窗口里做到了。一旦两者混用，方向是双向错的——回放通过会被读成生产通过（漏报）；而按回放算出来的时间差也会被当成生产余量（高估或低估）。贴边结论（本例余量 2 ms，相对 64 ms 约 3%）尤其需要标注口径，否则无法判断它是真实余量还是回放多出来的窗口撑起来的。

## 证据（切片原文）

末条 assistant 的首条发现：

> **高｜慢回放的自动判定不是生产 64 ms 口径。** 80 ms 生产在 **62 ms** 轮询停止配对，留 2 ms 收尾；125 ms 回放的 `pair_mod…`

同次交付的口径声明（说明结论来自静态审查而非运行验证）：

> 基线：`d354fa4594e2a05f406a0c9799fccca4082a50a3` + r19 未提交工作树，2026-12-03 00:30 +0800。仅静态审查和读取已有上板记录，未改文件、未跑测试或构建。

切片里的两个命令仅用于固定基线：`git log -1 --format='%H %cI %s'` + `rev-parse HEAD` → `d354fa45… d354fa45…`，以及 `git diff -U6 -- dss/c66_frame_post.c dss/ccm_pair.c dss/c66_profile.h include/adc_replay.h`。

## 边界

- **verified_by: human**：本条是只读静态审查得出的判断，切片内没有回放/运行输出佐证 62 ms、2 ms、80/125 ms 这些数值；正式引用前回代码与上板记录复算。
- 切片在该句 `pair_mod` 处被截断，回放侧的具体参数名与取值不可知；"125 ms 回放"只作为"周期更长"的实例，不外推其它档位。
- "80 ms 生产 / 64 ms 口径"两个数在原文同一句里并存，本提案不解释二者关系（哪个是帧周期、哪个是判定窗口未在切片中明说），只主张"比较前先对齐口径"。
- 若判定逻辑自带超时中断、不依赖窗口内轮询，本条不适用。

## 证据链接

- 会话切片：`session:01a23798-09db-7040-bfb4-b828930691c9`，命令块 1–2 与末条 assistant 原文。
