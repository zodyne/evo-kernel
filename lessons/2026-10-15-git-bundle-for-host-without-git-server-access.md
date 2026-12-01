---
id: git-bundle-for-host-without-git-server-access
type: lesson
status: candidate
scope: global
domain: git
tags: [git, bundle, 离线传输, scp, gitignore]
triggers:
  - "目标机 git ls-remote/clone 报 Permission denied (publickey) 或根本连不到 git 服务器（失败信号）"
  - "要把本地仓库连历史/分支一起搬到隔离网络里的机器"
  - "bundle 传过去 clone 后，构建报缺 .appimage 之类被 .gitignore 忽略的产物（失败信号）"
  - "git bundle create 该用 --all 还是单分支（要带走哪些 ref）"
  - "交付/迁移前盘点「被忽略但实际是构建输入」的文件"
created: 2026-10-15
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:3ce6c19e-95ee-464a-a74f-e64b07b58eb1
last_verified: 2026-10-15
superseded_by: null
schema_version: 1
---

# 目标机访问不了 git 服务器时，用 `git bundle --all` + scp + `git clone <bundle>` 同步仓库

**主张**：目标机没有 git 服务器凭据或网络不通时，在源机执行 `git bundle create <file> --all`，把 bundle 传过去，在目标机 `git clone <bundle>`，即可拿到完整历史与分支；但 bundle 只含 git 对象，被 `.gitignore` 忽略的构建产物不会进去，迁移/交付前要另盘点、另传输。

**为什么**：`git bundle` 把 refs 与对象打成一个可 `clone/fetch` 的文件，走已有的任意文件通道（scp/SMB/U盘）即可，不要求目标机能解析 git 服务器地址或持有服务器授权 key。代价是它只承诺 git 内容：未提交改动与 ignored 文件都不在包内。

**证据（session 3ce6c19e，命令 ↔ 结果）**
- 目标机上 `git ls-remote git@<lan-ip>` → `git : git@<lan-ip>: Permission denied (publickey,password).`（目标机没有该 git 服务器的授权 key）。
- 源机 `git bundle create /tmp/afm761.bundle --all` → 产物 `19M`，随后 `=== verify bundle === e083d7...`。
- `scp` 把 19MB bundle 传到目标机后，`unpack.ps1` 执行 → `=== clone from bundle === clone exit=0 === HEAD === e083d7f docs: ...`（HEAD 与源机一致）。
- 补盘：源机 `git status --ignored --porcelain` → `!! awr2e44p-main/awr2x44P_mmw_demoDDM.appimage`（会话当步自述为 `ignored-but-present files (build inputs that a bundle would MISS)`）。

**边界/反例**
- `--all` 带走所有 ref；只需一个分支时可 `git bundle create f.bundle main`，但目标机 clone 后就没有其他分支。
- bundle 不是工作区快照：未提交改动、被忽略文件都不在其中。目标机 clone 后若缺构建输入，先查 `.gitignore` 与 `git status --ignored`，别先怀疑 bundle 传输损坏。
- 本会话目标机是 Windows（用 PowerShell 执行 clone）；命令本身跨平台，Windows 侧注意路径与输出编码。
