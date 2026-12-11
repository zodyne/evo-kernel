---
id: secret-scan-output-location-not-content
type: lesson
status: validated
scope: global
domain: security
tags: [secret-scanning, credentials, audit-report, redaction, test-design]
triggers:
  - "写凭据/密钥扫描规则，决定报告里到底要不要打印命中的那一行"
  - "要把疑似 key/token 的证据贴给人工确认，纠结给多少上下文"
  - "扫描结果会落进 JSON 报告、提交进仓库或贴进会话（失败信号：输出里出现明文 secret）"
  - "给凭据扫描写测试，拿不准断言什么才算通过"
created: 2026-12-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a25d58-1c5e-77da-8816-b6b4c987acbe
last_verified: 2026-12-10
superseded_by: null
schema_version: 1
related: [mask-secrets-when-reading-config, git-show-head-verify-committed-secret-redaction]
---

# 凭据扫描只输出「路径:行 + 规则名」，绝不回显命中的内容

**主张**：密钥/凭据扫描的 finding 里只放三类信息——`相对路径:行号`、命中的**规则/模式名**（如 `api_key_assign`）、条数；匹配到的原文一律不打印、不写 JSON、不进摘要。报告措辞直接写明「内容不输出」，并用测试把这条约束钉住。

**为什么**：扫描报告天然会被贴进会话、写进 `.reports/data/*.json`、甚至提交进仓库，一旦回显原文，"扫描器"本身就成了泄漏通道。只给位置 + 规则名，已足够让人工按图索骥复核；而把"不回显"写成测试断言（报告里有 path/rule、没有 secret 值），才能防止后续加调试输出时把口子重新打开。

**边界 / 反例**：

- 不输出内容意味着复核者必须自己打开文件；在受限环境（分类器拦 `cat auth.json` 之类）这一步可能被阻断，得另走脱敏副本或掩码读取。
- 路径本身也可能敏感（内网主机名、用户名），报告若对外发送仍要过一遍脱敏。
- 规则名要稳定、可 grep；只给"疑似凭据 N 处"而不给规则名，多规则命中时无法区分该修哪条。
- 只报位置不等于判定了真假：finding 文案应保持"待人工确认"，不要写成"已泄漏"。

**证据**（session 01a25d58 切片，命令 ↔ 结果）：

- 代码里的报告文案：`grep -n "registered_exceptions\|私网地址\|待人工确认\|unclassified" scripts/dev_audit.py` ↳ `426: project_name, "R-017", f"疑似凭据赋值/URL 凭据 {medium_count} 处，待人工确认（内容不输出）", 798: finding.messa…`
- 报告里的实际行只给位置 + 规则名：↳ `RadarApp 高 9 疑似密钥/令牌特征 9 处（内容不输出）     .codex/agents/gsd-codebase-mapper.md:741 api_key_assign     .codex/agents/gsd-code…`
- 该约束有专门测试并在 `-v` 输出中出现：`test_r017_reports_location_and_rule_but_not_content (tests.test_dev_audit.DevAuditTests.test_r…)`；同套件整体通过 ↳ `Ran 105 tests in 10.971s  OK`

**失败信号（未来命中即该想本条）**：

- 报告/终端里出现 `sk-…`、`api_key = "…"` 这类原文片段——扫描器变成了 new leak。
- 测试只断言"findings 数 > 0"，没有断言"输出中不含匹配内容"。
- 为了"方便复核"临时打印命中行，之后忘了删。
