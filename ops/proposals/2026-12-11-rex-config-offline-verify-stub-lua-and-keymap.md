---
id: rex-config-offline-verify-stub-lua-and-keymap
type: lesson
status: candidate
scope: global
domain: rex
tags: [rex, init-lua, bindings, actions, jq, offline-verification]
triggers:
  - "改完 rex/init.lua 的 bind / action / window，要确认新配置真的被解析，而不是重启 Rex 靠手按"
  - "Rex 里按键没反应，分不清是 init.lua 语法错、action 没注册还是残留了旧 binding（失败信号）"
  - "脚本里跑 rex keymap/actions --json，想知道某条 binding 来自哪一行配置"
  - "不想为一个配置改动反复重启 Rex 或起交互窗口"
  - "rex 配置改动后只跑了 luac -p 语法检查就收尾（失败信号：语法过 ≠ 回调与 argv 对）"
created: 2026-12-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24f04-dfbb-72e5-a4dc-80e087fb0611
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [rex-init-lua-override-preflight]
---

# 改 rex/init.lua：先用 `lua -` 注入 stub 跑配置，再用 `rex --autostart=false keymap/actions --json` 对生效项做断言

**主张**：验证 Rex 配置改动分两层，都不需要重启 Rex。**第一层（离线）**：`lua - <init.lua> "$HOME"` 注入假的 `rex` 表（收集 `bind`/`action`/`window` 调用）后加载配置，直接断言"注册了什么 action、每个 binding 的键位、window 的 cwd 与 argv"——本会话因此拿到 `PASS: Rex callbacks, layout CWDs, four keybindings and Git argv`。**第二层（生效面）**：`rex --autostart=false keymap --json` 的每条 binding 都带 `source: init.lua:NNN`，可用 jq 断言"这 4 个 `prism_*` action 确实绑在预期键位上、且来自 init.lua"；`rex --autostart=false actions --json` 再断言 action 名集合，`rex ... config check` 则打印它实际读的 `path:` 与 bindings/actions 计数。两层都过，才说明"配置写对了且被真的加载"。

**为什么**：Rex 的 bind/action 是配置里拼出来的闭包和 argv，光靠 `luac -p` 只能证明语法通过；光重启手按只能证明"有个键有反应"，说不出 action 名、cwd 和 argv 对不对。而 `keymap --json` 的 `source` 字段能把"生效的键"回溯到配置文件的具体行，`config check` 的 `path:` 能证明运行时读的是哪一份 `init.lua`（本会话是 `~/.config/rex/init.lua` 这一份被链接进去的副本），两者合起来才能排除"改了另一份文件"。

**证据（切片命令 ↔ 结果）**：

1. 离线 stub 层：
   `lua - "$HOME/prism/config/rex/init.lua" "$HOME" <<'LUA' ... local actions, binds, windows = {}, {}, {} ...` → `PASS: Rex callbacks, layout CWDs, four keybindings and Git argv`。
2. 生效映射层：
   `rex --autostart=false keymap --json | jq -c '.bindings[] | select(.action | type == "string" and startswith("prism_"))'`
   → `{"keys":["shift+cmd+w"],"action":"prism_worktree","source":"init.lua:183"}`、`{"keys":["shift+cmd+3"],"action":"prism_pm"...}`（共 4 条，均带 `source: init.lua:NNN`）。
3. 加载面：
   `rex --autostart=false co...`（config check）→ `path: /Users/zodyne/.config/rex/init.lua exists: yes bindings: 4 removals: 0 modes: 0 actions: 4 settings: 0 resume rule...`。
4. action 集合：
   `env -u REX_CLIENT rex --autostart=false actions --json | jq -e '[.actions[] | select(.category == "Prism") | .name] | sort == [...]'` → `true`，随后列出 `prism_worktree / prism_pm / prism_dev / prism_arch`。

**边界 / 反例**：

- stub 层只证明"这段 Lua 能跑、回调参数符合预期"，不证明 Rex 真的加载了这份文件；必须配合第二层的 `path:` 与 `source:`。
- `source: init.lua:183` 是**行号**，改动文件后会漂移；断言应针对 keys/action 名，不要把行号写死进测试。
- `rex --autostart=false` 只影响是否自动拉起，不改变配置解析结果；脚本里还要注意别继承一个已有会话（本会话用了 `env -u REX_CLIENT`）。
- 本会话的 keymap/actions 输出是 4 条 `prism_*`；数量与名字属于当时的配置，引用时以 `jq -e` 断言集合相等，而不是断言"恰好 4 条"写死。

**失败信号（未来命中即该想起本条）**：

- 改完 init.lua 只跑了 `luac -p` / `bash -n` 就宣布"配置没问题"。
- 手按快捷键生效了，但说不出它绑的是哪个 action、window 的 cwd 与 argv 是什么。
- `keymap --json` 里那条 binding 的 `source` 不是你刚改的文件——说明改的是另一份 init.lua（链接/覆盖问题）。
