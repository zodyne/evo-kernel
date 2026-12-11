---
id: rg-glob-after-double-dash-treated-as-path
type: lesson
status: validated
scope: global
domain: forensics
tags: [rg, ripgrep, glob, exclusion, self-hit, session-jsonl]
triggers:
  - "用 rg 跨会话/日志目录搜关键词，同时想用 -g '!…' 排除当前会话或某个文件"
  - "rg 退出码是 2（Command exited with code 2），但输出里仍有本该被 -g 排除掉的文件（失败信号）"
  - "把排除写法从 '!2026-12-11*' 改成 '!**/2026-12-11*'，被排除的文件照样出现在 -l 清单里（失败信号）"
  - "用 rg -l 数『哪些会话提到过 X』，结果第一条就是正在执行这次搜索的当前会话"
  - "在 heredoc/脚本里拼 rg 命令，pattern 由 $1 传入、排除规则又接在路径后面"
created: 2026-12-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a263bc-2f9c-7257-880b-a853c82e74f0
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [forensic-grep-self-hit-current-session, rg-o-window-search-in-jsonl-transcripts]
---

# `rg` 的 `-g '!…'` 写在 `--` 之后会被当成路径参数：排除静默失效、退出码 2

**主张**：`rg -l -F -- "$1" <dir1> <dir2> -g '!<pattern>'` 这种写法里，`-g` 落在 `--` 之后，**不再被解析为选项，而是被当成要搜的路径**。后果有三层：① 终端上多出 `rg: -g: No such file or directory` 一类噪声（若 stderr 被 `2>/dev/null` 吞掉就看不到）；② 退出码变成 **2**；③ **排除规则完全不生效**，本该排除的文件照样进 `-l` 清单。要排除观察者/当前文件，`-g` 必须写在 `--` **之前**（或至少在 pattern 之前），或改成 `| grep -v '<子串>'` 后置过滤。

**为什么**：`--` 的语义是「选项到此结束，后面全是操作数」。很多人为了 pattern 里的 `-` 或以 `!` 打头的值安全，习惯把 `--` 放在 pattern 前；但只要排除规则是**事后追加**到命令尾部的（尤其在 heredoc 脚本里改参数时），它就会掉到 `--` 右边，静默退化成路径。此时 rg 仍会把真实目录扫全量，给出"看起来正常"的结果集——排除失败是无声的，唯一线索是退出码 2。

**证据（本会话命令 ↔ 结果，逐字）**：

1. 第一次（`-g` 在 `--` 之后）：
   ```bash
   cat > /tmp/s.sh <<'EOF'
   rg -l -F -- "$1" ~/.pi/agent/sessions ~/.claude/projects -g '!2026-12-11*' 2>/dev/null
   EOF
   ```
   跑 `"Pipeline filtered out by workflow rules"` 与 `"560f840"` →
   两条都命中 `/Users/zodyne/.pi/agent/sessions/--Users-zodyne-Dev--/2026-12-11T06-13-27-068Z_01a263bc-2f9c-7257-880b-a853c82e74f0.jsonl`（就是当天正在跑的这个会话文件，正该被排除），命令尾部附 `Command exited with code 2`。
2. 第二次只换 glob 写法：`-g '!**/2026-12-11*'` → **同一个文件仍在结果里**（改 glob 形态不是修法，问题是位置）。
3. 第三次去掉 `-g`，改成后置过滤：
   ```bash
   rg -l -F -- "$1" ~/.pi/agent/sessions ~/.claude/projects 2>/dev/null | grep -v '2026-12-11' || true
   ```
   同样三个 pattern（`"Pipeline filtered out by workflow rules"` / `"560f840"` / `"来源=api"`）→ **三条输出全空**。即前两次的"命中"100% 是观察者自己，语料里其实没有别的会话提过。
4. 机制复现（本机最小例，非会话产出）：`rg -l -F -- needle /tmp/rgtest -g '!2026-12-11*'` → `rg: -g: No such file or directory` / `rg: !2026-12-11*: No such file or directory`，rc=2，且**两个**文件都被列出；把 `-g` 挪到 `--` 前 → 只列未排除的那个，rc=0。

**边界 / 反例**：

- 本会话的 stderr 被 `2>/dev/null` 吞了，所以现场只有 `Command exited with code 2` 这一个线索；看不到报错不等于没报错。
- 只有当 `-g`（或任何选项）出现在 `--` 右边才触发。若 pattern 本身以 `-` 开头、必须用 `--` 兜住时，把 `-g` 写在 `--` 左边：`rg -l -F -g '!x*' -- -pattern dir/`。
- `| grep -v '<子串>'` 是粗过滤：路径或内容含该子串的其它文件会被一起滤掉（此处按日期前缀排除当前会话够用）。要精确排除单文件，用 `-g '!<精确文件名>'` 并放在 `--` 前。
- 排除生效也**不代表结果可信**：剩下的命中仍可能是"提及"而非"发生"（见 related 两条）。
- 退出码 2 还有别的来源（目标目录不可读等），本条只主张"排除规则失效时 rc 会是 2，rc≠0 时先怀疑参数位置"。

**失败信号（未来命中即该想起本条）**：

- `-g '!…'` 明明写了，被排除的文件还在 `-l` 输出里，而你想的是"glob 写法不对"。
- rg 命令 rc=2 却仍打印命中清单，直接被当成"搜索成功"。
- 在会话/日志目录里数"谁提到过 X"，剔不掉当前会话，于是得到"语料里有证据"的假阳性。
