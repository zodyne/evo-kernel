---
id: claude-code-sleep-tail-blocked-use-completion-marker
type: playbook
status: validated
scope: global
domain: claude-code
tags: [claude-code, bash-tool, 后台任务, 完成标记, 轮询]
triggers:
  - '在 Claude Code 里等后台长任务（数据采集/批量统计）跑完再读结果'
  - '写 sleep N; tail <log> 被内置检查拦下，报 Blocked: … use Monitor（失败信号）'
  - '后台命令输出文件里没有完成标记，不知道该轮询什么'
  - '把长任务放后台（... > log 2>&1 &）后要判它跑完没有'
created: 2026-10-12
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:7809be6a-97c1-4812-9e8c-a25816e72a23
last_verified: 2026-10-12
superseded_by: null
schema_version: 1
related: [claude-code-bash-timeout-background-task-output-path, stop-condition-on-hour-scale-metric-is-not-a-stop-condition]
---

# Claude Code 拦 `sleep N; tail`：等后台任务要轮询完成标记或用 Monitor

**主张**：Claude Code 的内置安全策略会拦下 `sleep N; tail <log>` 这类「定长等待 + 读输出」组合，返回 `<tool_use_error>Blocked: sleep … To wait for a condition, use Monitor`。等后台任务应改为轮询日志里的完成标记：启动时把 `rc=$?` 追加进输出文件（`(cmd > log 2>&1; echo "rc=$?" >> log) &`），再用 `for i in $(seq 1 N); do grep -q '^rc=' log && break; done` 之类的循环等标记出现后再读结果；分钟级以上的任务优先用 harness 的 Monitor/等待条件设施。

**为什么**：`sleep N; tail` 是盲等，命不中任务完成时刻（太短读不到、太长白等），且 `tail` 在任务还没写出内容时给出误导性的空/半截输出；完成标记把「何时可以安全读」变成日志里可判定的条件。

**证据（切片命令 ↔ 结果）**
- `sleep 45; tail -3 /tmp/claude-501/cap32.txt` → `✗ <tool_use_error>Blocked: sleep 45 followed by: tail -3 /tmp/claude-501/cap32.txt. To wait for a condition, use Monitor …`（内置检查直接拦下，命令没有执行）。
- 本会话后台启动 + 完成标记写法：`(python3 docs/spc865_grating_study.py capture --files 32 > /tmp/claude-501/grat_cap2.txt 2>&1; echo "rc=$?" >> /tmp/claude-501/grat_cap2.txt) &`。
- 本会话轮询写法：`S=…; for i in $(seq 1 55); do grep -q '^rc=' $S/analyze…` → 随后拿到分析脚本的完整结果 `已保存 output/doa_benchmark/QD-6_all.npz（9.0 MB）…`。

**边界 / 未验证**
- 这条拦截来自 Claude Code 的内置检查（本会话运行在 Claude Code）；pi 或其他 harness 是否同样拦截未验证。
- 轮询循环本身也占会话轮次；长任务用 Monitor/等待条件设施更合适（这也是拦截提示给的建议）。
- 「标记文件一定被回读到」在本会话没有逐次单独证明；能直接对账的是 `grep -q '^rc='` 轮询之后拿到了分析结果。

**失败信号（未来命中即该想起本条）**
- 看到 `sleep <N>; tail` 或 `sleep <N>; cat` 的组合被 Blocked。
- 后台任务的输出里没有完成标记，只能靠固定等待时间猜它跑完没有。
