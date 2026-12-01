---
id: gitlab-variant-pipeline-package-prune
type: lesson
status: candidate
scope: global
domain: ci-cd
tags: [gitlab, package-registry, pipeline-cleanup, variant, release-hygiene]
triggers:
  - "在发布仓库上跑验证性流水线后，Package Registry 多出 variant-<日期>-<版本>-<sha> 这类一次性包"
  - "包仓库里混着 libsuc221-variant 这类验证产物，要判断该不该留"
  - "准备宣布某版本已发布，但包列表里分不清哪个是正式包（失败信号）"
  - "同一条分支上堆了多条验证流水线（#83/#84/#85），要脚本化清场"
  - "用 API 删 GitLab 包和流水线（无 UI 或需可复核）"
created: 2026-10-19
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:ae011979-009b-4e91-ad79-3bf796ca0e35
last_verified: 2026-10-19
superseded_by: null
schema_version: 1
related: [gitlab-release-version-empty-pipeline-green-no-release]
---

# 验证流水线会往包仓库落一次性 variant 包：验证完按包名+版本+sha 与流水线 id 删掉

**主张**
在发布仓库上跑"只验证不发布"的流水线，仍会向 Package Registry 写入一个一次性包（本例 `libsuc221-variant` / 版本 `variant-20261019-v1.0.12-beta-f40ec37`）并新增流水线记录。验证通过后必须显式清理：按「包名 + 版本（含日期与提交 sha）」删包、按流水线 id 删流水线，否则包仓库里长期留着非发布产物，"哪个是正式包"要靠猜。

**为什么**
`package` 作业与"是否发布"是两个独立开关：发布号留空只关掉 Release/标签，不会关掉打包上传。留下的包带日期与 sha，肉眼看像正式产物，后续审计或下一次发布很容易把它当成交付物引用。

**证据（本会话命令 ↔ 结果，切片）**
- 验证流水线 #85 的 `package` 作业 success（`== 流水线 #85  success ... package success`），包因而落库。
- 清理动作与结果逐项可见：`包已删： libsuc221-variant variant-20261019-v1.0.12-beta-f40ec37 流水线 #85（api，success）已删 流水线 #84（push，success）已删 流水线 #83（push...`。
- 清理是脚本化的（经 GitLab API，用 scratchpad 里的 `gl.py` 封装发请求），不是手工点 UI。

**边界 / 反例**
- 若该 variant 包本身就是要交付的产物（例如给下游做回归的候选包），不要删——先确认它是否被 release 描述/清单引用。
- 删流水线会连带删掉它的作业日志，事后复盘"这次验证到底跑了什么"就没了；需要留证时先把作业列表/关键日志落盘再删。
- 本项目包名/版本命名（`<repo>-variant`、`variant-<YYYYMMDD>-<version>-<sha>`）是清理时的匹配依据；换项目要先确认命名规则，别按前缀一刀切删掉正式包。
