---
id: cn-local-info-prefer-gov-news-sources
type: lesson
status: candidate
scope: global
domain: research
tags: [web-research, curl, anti-bot, chinese-web, source-selection]
triggers:
  - "curl 抓中文网页，正文只有「百度安全验证」一类人机校验字样（失败信号）"
  - "调研中国地方政策/场馆/法规，要拿政府门户或本地新闻的原文"
  - "搜索结果指向 baike.baidu.com 等百科词条站，犹豫能不能当一手来源"
  - "批量抓中文站点前，要在政府门户/本地新闻与百科/点评类 UGC 站之间选抓取源"
  - "curl 抓中文页面正文为空或极短，要判断是反爬还是页面真没内容（失败信号）"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a11ab8-1322-71f7-8645-d961f80ba4de
last_verified: 2026-10-09
superseded_by: null
schema_version: 1
related: [http-200-may-be-bot-check-page, community-research-rss-api-first, mdpi-pdf-direct-link-403]
---

# 抓中文地方公共信息：政府门户与本地新闻站直连可用，百度百科返回人机校验页

## 主张

做中国地方性公共信息（政策法规、场馆现状、水域管理规定）调研时，政府门户（`*.gov.cn`）与本地新闻/官媒站用
`curl -sL --max-time 25 -A "Mozilla/5.0" <url>` 直接抓 HTML、再按标签去壳就能拿到正文；
`baike.baidu.com` 同一抓取姿势返回的是「百度安全验证」人机校验页，不能当一手来源。
选源时把预算给政媒站点，判成功的标准是「抓到的正文里能 grep 到目标信息」，不是 HTTP 200。

## 为什么

政媒站点多为服务端渲染的静态 HTML，正文在首屏，不需要 JS 渲染或登录态；百科/词条站有反爬/风控，
curl 拿到的是校验页。若不复核正文就采信，会把「没抓到」静默错当成「官方页面里没写」。

## 证据（切片命令 ↔ 结果，逐字摘）

- 成功拿到正文（同一会话、同一类抓取姿势）：
  - `curl -sL --max-time 25 -A "Mozilla/5.0" "http://www.wangcheng.gov.cn/.../t20230906_11213146.h..."` →
    返回《长沙市望城区禁捕水域垂钓管理办法》通知标题与元数据；
  - `curl -sL --max-time 25 "https://news.changsha.cn/xctt/html/110187/20250723/205202.shtml"` →
    返回「8月1日起施行！长沙这些重点水域常年禁捕」正文；
  - `hn.rednet.cn`（红网）→ 返回「焕新升级！在望城这个公园，玩出新花样！」正文；
  - `wangchengnews.cn` → 返回公园森林覆盖率 77.51% / 景点 108 处等正文数字；
  - `chinaleifeng.com` → 返回「中国雷锋网，由湖南雷锋纪念馆主办」导航与正文。
- 失败对照：同批命令里抓 `https://baike.baidu.com/item/%E9%9B%B7%E9%94%8B%E5%85%AC%E5%9B%AD` 的分支，
  输出为 `百度安全验证`（人机校验页，非词条正文）。

## 边界 / 反例

- 反爬策略与站点改版会变，本条不是域名黑白名单；可靠判据始终是「正文里能否 grep 到目标短语」。
- 政媒站点也会限流/改版：抓取要带 `--max-time`，并在解析前按 `http-200-may-be-bot-check-page` 检查校验页特征。
- 百科站不是无条件不可用，只是不能作为 curl 一手来源；确实需要其内容时找转载源/快照交叉核对。

## 失败信号（未来命中即该想起本条）

- 抓回来的「正文」是「百度安全验证」「请输入验证码」这类字样。
- 因为抓不到就把结论写成「官方没有写/没有规定」，而不是换政媒源再搜一轮。
- 调研地方政策时先在百科/点评类站点上花多轮，而不是直接去政府门户和本地新闻。
