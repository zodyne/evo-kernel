---
id: git-pathspec-literal-magic-unsupported
type: lesson
status: validated
scope: global
domain: git
tags: [git, pathspec, literal, script-portability, exit-128]
triggers:
  - "脚本里给 git 命令传 `:(literal)<path>` / `:(glob)` 这类 pathspec magic 来限定路径"
  - "批量 git 调用里某条 exit 128，输出只有 pathspec magic not supported by this command（失败信号）"
  - "想把目录名当字面值传给 git，怕被当成通配符，第一反应是加 magic 前缀"
  - "同一段 git 调用在本机能跑、换台机器/换个子命令就失败"
created: 2026-12-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a25d58-1c5e-77da-8816-b6b4c987acbe
last_verified: 2026-12-10
superseded_by: null
schema_version: 1
related: [git-diff-exclude-docs-pathspec-for-code-recon]
---

# `:(literal)` pathspec magic 不是通用能力：脚本里用了会 exit 128，交付脚本别依赖 magic

**主张**：在自动化脚本里把路径写成 `:(literal)<path>` 来强制字面匹配，会在当前这台机器的 git 上直接失败：`fatal: <path>: pathspec magic not supported by this command: 'literal'`，退出码 128，整条脚本中断。跨机器/跨 git 版本交付的脚本不要依赖 `:(…)` magic；需要限定路径时用普通相对路径（配 `--` 分隔），是否可用先在目标机探一次。

**为什么**：pathspec magic 的支持范围取决于 git 版本与**具体子命令**（同一台机器上有的子命令认、有的不认），一旦写进脚本就等于把脚本绑死在某套组合上。而这条 fatal 出现在批量流程里时，前面的仓已经跑过、后面的全断，失败点还很容易被误读成"路径不存在"。

**边界 / 反例**：

- 本次切片只记录了这条 fatal 与退出码，**没有**记录替代写法的实测结果（普通路径 / `--literal-pathspecs` 都未在本会话验证）。
- 手工一次性命令里用 magic 问题不大（失败立刻能看到）；问题专指被批量调用、无人盯着的脚本。
- 反过来也别因为这条就断言"本机 git 没有 pathspec magic"——同一台机器上别的子命令可能支持；报结论时要写清是哪个子命令、哪个 git 版本。

**证据**（session 01a25d58 切片，命令 ↔ 结果）：

- `cd "$HOME/workspace/prism-wt-governance" && PYTHONDONTWRITEBYTECODE=1 "$HOME/prism/.venv/bin/python" - <<'PY' …` ↳ `128 fatal: outputs: pathspec magic not supported by this command: 'literal'`（该次运行只有这一行输出，退出码 128，脚本在这里断掉）

**失败信号（未来命中即该想本条）**：

- 批量脚本在某个仓返回 128，唯一线索是 `pathspec magic not supported`。
- 本地手工跑同一条 git 命令成功，脚本里失败——先怀疑 magic 与子命令/版本组合。
- 为了让路径"绝对安全"而在脚本里加 `:(literal)`，但没在目标机器上验证过。
