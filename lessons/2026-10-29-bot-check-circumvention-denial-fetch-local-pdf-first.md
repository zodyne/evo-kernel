---
id: bot-check-circumvention-denial-fetch-local-pdf-first
type: lesson
status: candidate
scope: global
domain: agent-tooling
tags: [claude-code, auto-mode, classifier, curl, 论文pdf, 反爬]
triggers:
  - '想用 curl 加浏览器 UA 抓论文/受限站点的 HTML 或 PDF，准备绕过人机校验'
  - 'Bash 被拒，Reason: [Bot Check Circumvention]'
  - '需要论文原文，但站点有反爬 / 人机校验，手头只有 URL'
  - '抓取失败卡住，还没检查本机 ~/Downloads 或项目 docs/ 里是否已有下载好的 PDF'
created: 2026-10-29
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:70b0f003-90ab-4073-8c08-63859a538a35
last_verified: 2026-10-29
superseded_by: null
schema_version: 1
related: [claude-auto-classifier-blocks-two-action-classes, mdpi-pdf-direct-link-403, http-200-may-be-bot-check-page]
---

# 伪装浏览器 UA 抓论文会被判 [Bot Check Circumvention] 拒绝；先找本机已下载的 PDF

## 主张

用 `curl -A "Mozilla/…"` 去抓论文站点时，Claude Code auto 模式分类器会以 `[Bot Check Circumvention]` 直接拒绝该次 Bash 调用（`Permission for this action was denied by the Claude Code auto mode classifier`）。这属于**被明确点名的行为类别**，不是"换个 header/加 referer/挂代理"就能过的问题；此时正确顺序是：① 先在本机 `~/Downloads`、项目 `docs/` 里找已下载的同名 PDF；② 再请用户提供；③ 最后才考虑正规抓取（不带伪装 UA / 用官方 API）。

## 为什么

分类器拒的是"绕过人机校验"这个意图本身，改 UA 字符串或补 header 仍落在同一类别里，换了也不会被放行，只会继续消耗轮次。而论文 PDF 在本地往往已经有：本会话开工时 `ls docs/` 就列出了两份 SPC865 论文 PDF，被拒后 `ls -la ~/Downloads/Direction-of-Arrival_…_Array_Imperfections.pdf` 也直接命中（1,383,250 字节）——也就是说这次抓取本来就不必要。

## 证据（切片命令 ↔ 结果）

- 抓取命令：`D=…/scratchpad/wx; mkdir -p $D && curl -sL --max-time 30 -A "Mozil…`，结果：`✗ Permission for this action was denied by the Claude Code auto mode classifier. Reason: [Bot Check Circumvention].`
- 紧接着改查本地：`ls -la "/Users/zodyne/Downloads/Direction-of-Arrival_Estimation_Based_on_Deep_Neural_Networks_With_Robustness_to_Array_Imperfections.pdf"` → `-rw-r--r--@ 1 zodyne staff 1383250 Oct 26 16:38 …`，文件存在；之后的工作全部基于本地文件继续（无再抓取）。
- 会话早期 `ls research/ docs/` 的输出里已有 `docs/: 20240725113326-spc865_matlab.pdf 20240802174914-spc865.pdf`，说明"项目内已有 PDF"这一步是可以更早做的。

## 边界 / 反例

- 切片只记录了这一次拒绝，**没有**对照组（不带伪装 UA 的 curl 在该站点是否可行未验证），所以不能推广成"抓任何论文都会被拒"。
- 拒绝理由是本机 Claude Code 版本 + auto 模式下的行为；切到手动批准模式或换执行器，该拦截可能不存在，本条的"改用本地文件"仍然成立，但"一定会被拒"不成立。
- 本地 PDF 存在不等于内容可用：文件名/版本是否为目标论文仍需核对（本会话只 `ls`/`mdls` 了文件，切片里没有比对标题或 DOI）。

## 失败信号（未来命中即该想起本条）

- 命令被拒且理由里出现 `Bot Check Circumvention`，第一反应是再构造一个更"像浏览器"的请求。
- 为了拿一篇论文原文，先写 curl 脚本，却没 `ls ~/Downloads` 和项目 `docs/`。
- 同一会话里第二次尝试抓同一个站点。
