---
id: track-keyword-grep-hits-git-tracked
type: lesson
status: candidate
scope: global
domain: grep
tags: [grep, false-positive, keyword-inventory, word-boundary, radar]
triggers:
  - "在代码仓库里清点算法实现（跟踪/聚类/CFAR）到底落在哪一层，用裸关键词 grep 计数"
  - "grep 命中行里只有 'not tracked by git' 这类英文话语、没有任何代码符号（失败信号：假阳性）"
  - "要给『仓库里没有跟踪/聚类实现』这种否定结论取证"
  - "rg -i 'track' 的命中零零散散，分不清是算法还是 git 动词"
created: 2026-12-01
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23096-8384-7778-b1a8-5bada2e52cdf
last_verified: 2026-12-01
superseded_by: null
schema_version: 1
related: [callsite-count-includes-prefix-sibling-function, algommw-cluster-mode-off-per-cell-points]
---

# 裸关键词 `track` 会被 `tracked by git` 命中

**主张**：在代码仓库里清点跟踪类实现时，用裸词 `track`（`rg -i "dbscan|cluster|kalman|track|cfar|..."`）会被英文动词 `tracked` 命中——最典型的是注释里的 `not tracked by git`。这类命中不含任何代码符号，必须按「命中行里有没有标识符/调用形态」剔除，或改用词边界/领域搭配（`\btrack(er|ing)?\b`、`航迹`、`kalman`）再计数。

## 为什么

关键词清点的目的通常是**否定结论**（"这一层没有跟踪算法"）或**分层判断**（"CFAR 在设备端不在 host 侧"）。`tracked` 与 `track` 在子串层面不可区分，但一个词是 git 的版本控制语义、一个是雷达航迹语义；被它污染的命中数会让否定结论失效，也会让人把构建脚本误当成算法实现。判定成本极低：看一眼命中行有没有代码符号即可，但漏看就会写进结论。

## 边界

- 只在被扫的**路径集合**内成立：`tools/*.py tools/adc_replay/*.py` 的零结果不能外推成"全仓没有跟踪代码"。
- 反向风险：加了词边界仍会漏掉 `tracks`、`tracker`、`Tracking` 等词形，边界模式要覆盖词形而不是只写 `\btrack\b`。

## 证据（本会话切片，命令 ↔ 结果逐字）

```
$ cd /Users/zodyne/Dev/afm761-dev/awr2e44p-main && rg -n -i "dbscan|cluster|kalman|track|cfar|hough|connected" tools/*.py tools/adc_replay/*.py | head -
  ↳ tools/gen_mss_autogen.py:5:mss/mss_autogen.mk is a build input that is not tracked by git. Without it the tools/gen_mss_
```

六个算法关键词的并集，在被扫的两个目录里只回了这**一行**；该行除 `tracked`（来自 `not tracked by git`）外不含 `dbscan|cluster|kalman|cfar|hough|connected` 中任何一词，所以这条命中是 git 动词，不是跟踪算法。同一会话里 host 侧算法盘的结论（末条 assistant 片段："CFAR 是在 C/HWA 侧做"）就建立在这类清点之上——一次误命中足以让"host 侧有没有这条链路"的判断反转。
