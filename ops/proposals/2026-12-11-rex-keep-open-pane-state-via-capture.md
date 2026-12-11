---
id: rex-keep-open-pane-state-via-capture
type: lesson
status: candidate
scope: global
domain: rex
tags: [rex, pane, capture, interactive-auth, keep-open, hidden-input]
triggers:
  - "在 Rex 的 --keep-open 窗格里跑交互式授权 / 需要隐藏输入的 CLI，要判断它是在等输入还是已结束"
  - "rex block call -b <block> process 返回 running=null / last_exit=null，拿不准任务还在不在跑（失败信号）"
  - "往 Rex 窗格喂 stdin 之前要确认提示符已经出现"
  - "一次授权流程里先后开了多个 Rex 窗口，不确定哪个窗格在等输入"
  - "agent 在 bash 里等一个需要键盘交互的命令，等不到任何输出（失败信号）"
created: 2026-12-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24f04-dfbb-72e5-a4dc-80e087fb0611
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [macos-window-id-churn-recheck-before-action]
---

# Rex keep-open 窗格的状态要看 `rex capture` 的屏上文案，`block ... process` 的 running/last_exit 可能是 null

**主张**：在 Rex 里用 `rex window new ... --keep-open` 起一个交互式窗格（OAuth、`glab auth login` 这类要隐藏输入的命令）后，**不能用 `rex block call -b <block> process` 判断它是否还在跑**——本会话在授权流程刚被拉起（同一命令打印 `Authorization invoked the browser` / `Authorization prompt opened`）时查该 block，得到的是 `{"running":null,"last_exit":null}`，两字段都没有信息量。可靠的判据是读屏：`rex capture -b <block> --trim | rg -q '<哨兵文案>'`，命中即可确认"窗格正在等隐藏输入"，再决定是否喂 stdin。

**为什么**：`--keep-open` 的窗格在命令结束后仍然存在，`running` 为 null 既可能是"没在跑"也可能是"这个 block 不通过该字段暴露状态"；`last_exit` 为 null 同理不能当成"还没结束"。本次正是靠 capture 的文案（`输入不回显`）才把"等待隐藏输入"和"已经退出/还没开始"区分开，避免了对一个空 stdin 干等或误判授权失败。

**证据（切片命令 ↔ 结果）**：

1. 起窗格：`rex window new 'Prism · GitLab 授权' -c "$HOME/prism" --keep-open --json -- /bin/bash -lc '...'` → `{"window_id":"window:01a24f54-...","block_ids":["block:01a24f54-..."]}`。
2. process 查询无信息：`block=block:01a24f50-...; rex block call -b "$block" process | jq -c '{running, last_exit}'` → `{"running":null,"last_exit":null}`，同一条命令随后打印 `Authorization invoked the browser` / `Authorization prompt opened`（说明流程其实已经动起来了）。
3. capture 判据有效：`if rex capture -b block:01a24f71-... --trim | rg -q '输入不回显'; then printf '%s\n' 'Rex 授权窗格正在等待隐藏输入。'` → `Rex 授权窗格正在等待隐藏输入。`。
4. 多窗格定位：`rex window ls --json | jq -c '.windows[]? | select(tostring | contains("授权")) | {id: ..., label: ...}'` → `{"id":"window:01a24f54-...","label":"Prism · GitLab 授权"}`（按标签找窗格，而不是靠记住窗口 id）。

**边界 / 反例**：

- `running=null` 不等于进程已死，也不等于还活着——它就是不可用信号，别拿它反推任何一个结论。
- 哨兵文案是**具体 CLI 的提示语**（本次是 `glab auth login` 的“输入不回显”），换工具就要换哨兵；`rg -q` 只用来做布尔判断，别把整屏 capture 打出来（可能含敏感信息）。
- capture 只能证明"屏幕上有这句话"，不能证明凭据已写进 keyring；授权是否真的生效要另测（本会话后续用 `glab api` 实际调用验证）。
- 窗格与 block 会随 `activate`/新窗口变化，喂输入前应重新 `rex window ls` 定位当前 id，而不是复用旧 id（见 related 的 macOS 窗口 id 抖动条目）。

**失败信号（未来命中即该想起本条）**：

- 你看到 `{"running":null,"last_exit":null}` 就判断"那个后台授权没起来"，于是又开一个窗格。
- 在 agent 的普通 bash 里跑一个会提示输入的命令，卡在无输出状态——它本来就不该在那里跑，应该放进 `--keep-open` 窗格并用 capture 读提示。
