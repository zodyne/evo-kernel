---
id: ssh-options-in-variable-not-word-split
type: lesson
status: candidate
scope: global
domain: shell
tags: [zsh, ssh, 变量展开, word-splitting, sshpass]
triggers:
  - "ssh/sshpass 报 command-line line 0: keyword <x> extra arguments at end of line（失败信号）"
  - "把多个 -o 选项拼进一个变量再展开传给 ssh"
  - "从 bash 习惯搬到 macOS zsh，参数没有被按空格拆开"
  - "sshpass -e ssh $OPTS ... 的选项来自变量，报选项解析错误"
created: 2026-10-15
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:3ce6c19e-95ee-464a-a74f-e64b07b58eb1
last_verified: 2026-10-15
superseded_by: null
schema_version: 1
related: [2026-07-27-zsh-unquoted-glob-arg-no-matches]
---

# 多个 ssh `-o` 别用字符串变量传：zsh 不分词，整个变量会变成单个参数

**主张**：把一组 ssh 选项（`-o StrictHostKeyChecking=... -o UserKnownHostsFile=...`）存进字符串变量、再以 `$OPTS` 形式展开传给 ssh/sshpass 时，ssh 会把整串当成一个参数，报 `command-line line 0: keyword <x> extra arguments at end of line`。该会话的命令执行 shell 是 zsh（macOS 默认），默认不做 bash 式 word splitting；选项应写成数组（`opts=(-o A -o B); ssh "${opts[@]}" ...`）或直接内联。

**为什么**：`ssh -o` 的值里带空格时，配置解析器会把它拆成 keyword + 多余实参；错误里出现的正是 `stricthostkeychecking` 这个 keyword。bash 会把未加引号的 `$OPTS` 按空格分词、每个 `-o` 各就各位；zsh 默认参数展开不参与 IFS 分词，整串原样作为一个参数交出去，于是同一条命令在 bash 里能用、换到 zsh 就炸。

**证据（session 3ce6c19e，命令 ↔ 结果）**
- `SSHOPTS="-o StrictHostKeyChecking=accept-new -o UserKnownHostsFile=/tmp/kh179 -o ConnectTimeout=15 -o LogLevel=ERROR"`，随后 `sshpass -e s...` → `command-line line 0: keyword stricthostkeychecking extra arguments at end of line`。
- 下一条命令把全部 `-o` 直接内联进 `sshpass -e ssh -p 2222 ...`，不再出现选项解析错误；随后的 ssh/scp 探测正常（拿到 `SSH-2.0-OpenSSH_for_Windows_9.8` banner 等）。
- shell 是 zsh 的旁证：同会话 `grep -rhoE '...' *.py` → `(eval):3: no matches found: *.py`（zsh 的 glob 报错格式）。

**边界/反例**
- bash 下未加引号的 `$SSHOPTS` 会按空格分词，同样的写法可能碰巧能用；这条正是「从 bash 抄到 macOS」的盲区，换 shell 后要复验。
- 变量里含 `%`、空格的值本来就容易出错；ssh 选项用数组最稳。
