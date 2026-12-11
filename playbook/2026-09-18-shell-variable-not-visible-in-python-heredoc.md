---
id: shell-variable-not-visible-in-python-heredoc
type: lesson
status: validated
scope: global
domain: shell
tags: [bash, python, heredoc, environment-variable, nameerror]
triggers:
  - "在 bash 里 `W=/path` 后紧跟 `python3 - <<'EOF'`，heredoc 体里直接引用 `{W}`"
  - "python heredoc 报 NameError: name 'W' is not defined，但同一条命令里 W 刚赋过值（失败信号）"
  - "想把 shell 里算好的路径/参数带进 `python3 - <<'EOF'` 内联脚本"
  - "排查 python3 内联脚本为什么读不到 shell 变量（是没 export 还是要 os.environ）"
created: 2026-09-18
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3a0-29e6-73b1-bdd8-c2e9d09f8226
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [heredoc-in-and-chain, python-heredoc-nested-double-quote-syntax-error]
---

# shell 变量不会自动出现在 `python3 - <<'EOF'` 的 Python 命名空间里

**主张**：`W=/path; python3 - <<'EOF'`（以及 `W=/path python3 - <<'EOF'` 前缀形式）都不会在 Python 里创建名为 `W` 的变量。引号 heredoc 的正文是**原样的 Python 源码**，引用 `{W}` 直接 `NameError: name 'W' is not defined`，与 shell 侧刚赋过值无关。

**为什么**：`W=…;` 只是在当前 shell 里创建了一个 shell 变量，**不进环境**；`W=… python3` 前缀最多把 W 放进**子进程环境**，Python 想读还得 `os.environ['W']`。Python 命名空间只由 Python 代码里的赋值创建，shell 变量名不会自动映射过去。

**修法（按稳妥程度）**
1. 把值直接写进 heredoc 里的 Python 源码：`W = "/Users/…/workspace"`（本会话采用，立即恢复）；
2. 改成 `export W` 或前缀形式后，在 Python 里 `os.environ['W']`；
3. 去掉 heredoc 的引号（`<<EOF`），让 shell 先展开 `$W`——能用，但 `$`、反引号、反斜杠也会一并被 shell 展开，含正则/模板的脚本会变形，不推荐。

**边界/反例**
- 只有 `<<EOF`（无引号）才会发生 shell 侧变量展开；`<<'EOF'`（带引号）是原样传递，正因如此 shell 变量进不了 Python 源码。
- 与 `heredoc-in-and-chain`（`&&` 链上游失败导致 heredoc 不执行）、`python-heredoc-nested-double-quote-syntax-error`（内层引号导致 SyntaxError）不是同一坑：本条既不报语法错、也不受上游成败影响，是**变量可见性**问题。
- 嵌套 heredoc 的解析错误（另一条）会把整个语句杀死；本条的 NameError 是 Python 运行到那一行才抛，前面的 import 已经成功。

**证据（session 01a0b3a0 切片，命令 ↔ 结果）**
- 失败：`W=/Users/zodyne/Documents/桌面归档-2026-09-16/目录/workspace; python3 - <<'EOF'`，脚本第 2 行 `wb = openpyxl.load_workbook(f"{W}/reports/无人机避障雷达_W39_周报.xlsx")` → `Traceback (most recent call last): File "<stdin>", line 2, in <module> NameError: name 'W' is not defined`。
- 修复重跑：下一条命令把路径写成 Python 源码里的字面量（`W="/Users/zodyne/Documents/桌面归档-2026-09-16/目录/workspace"` 定义在 heredoc 内），同一脚本正常输出 `item rows: 12 ['P08\n↔P11', …]`。
