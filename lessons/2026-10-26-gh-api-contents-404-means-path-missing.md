---
id: gh-api-contents-404-means-path-missing
type: lesson
status: candidate
scope: global
domain: tooling
tags: [gh, github-api, contents-api, 404, repo-inspection]
triggers:
  - "gh api repos/<owner>/<repo>/contents/<子目录> 返回 {\"message\":\"Not Found\"}"
  - "调研仓库有没有 data/、models/ 等子目录，准备据一次 404 判定项目没有该内容（失败信号）"
  - "同一个仓库刚才还能搜到，换 contents 接口却 404，怀疑仓库被删或改名"
  - "要确认 GitHub 仓库里某个目录是否存在，手上只有一次 contents API 的结果"
created: 2026-10-26
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:0be058a1-9c81-446f-b5c3-35c86f4c864f
last_verified: 2026-10-26
superseded_by: null
schema_version: 1
related: [github-api-tree-inspect-before-clone, github-wrong-owner-path-silent-not-found]
---

# `gh api .../contents/<子目录>` 的 Not Found 只否定该路径，不否定仓库

**主张**：对一个已确认存在的 GitHub 仓库，`gh api repos/<owner>/<repo>/contents/<子目录>` 返回 `{"message":"Not Found"}` 只能说明该子目录路径取不到（不存在或拼写不对），不能据此判断仓库不存在、被删或改名。先列仓库根目录或拉 git tree 找到真实路径，再下「没有数据集/没有该实现」的结论。

**为什么**：contents API 的 404 是路径级信号，仓库级存在性由 `repos/<owner>/<repo>` 决定；两者混用会把「目录名猜错」升级成「项目没有这份数据」的错误结论。本会话里 `presenseradar/openradar` 刚在搜索结果中以 ★953、pushed 2024-04-30、Apache-2.0 的身份出现，随后对它的 `contents/data` 请求却返回 Not Found —— 仓库明明在，缺的是 `data/` 这个顶层路径。

**证据（会话切片命令 ↔ 结果）**：
- `printf ... presenseradar/openradar ...` 批量查询输出：`== presenseradar/openradar : ★953 | pushed 2024-04-30T09:40:08Z | lic Apache-2.0 | Jupyter Notebook | An open source lib...` —— 仓库存在且可公开读取。
- `gh api repos/presenseradar/openradar/contents/data --jq '.[].name'`
  → `{"message":"Not Found","documentation_url":"https://docs.github.com/rest/repos/contents#get-reposi..."}`
- 紧接着切片里出现 `== openradar top` 的仓库顶层列举命令，说明处置方向是回到根目录确认真实目录名，而不是判定仓库没了。

**边界 / 反例**：
- 若还没有独立证据证明仓库存在，404 也可能来自私有仓库/无权限（GitHub 对无权限仓库同样回 404）或 owner/repo 拼写错误；此时应先 `gh api repos/<owner>/<repo>` 或列根目录，再谈子路径。
- 只实测了顶层 `data/` 缺失这一例；子目录存在但为空、或路径大小写不符，切片里没有样本，不能据此推断具体原因。
- 本条不替代「先看 tree 再决定是否 clone」的调研流程（见 related），只约束 404 的解读口径。
