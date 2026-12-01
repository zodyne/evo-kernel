---
id: matlab-batch-license-probe-hangs-pkill
type: lesson
status: candidate
scope: global
domain: matlab-runtime
tags: [matlab, macos, headless, batch, license, background, pkill]
triggers:
  - "用 /Applications/MATLAB_R2024a.app/bin/matlab -batch 跑探针/脚本，命令长时间不返回（本机实测 >240s）"
  - "matlab -batch 里带 license('test', ...) 查 toolbox 许可（失败信号：无输出、不退出）"
  - "命令被工具超时转入后台、MATLAB_R2024a 进程仍存活，要收尾清理"
  - "想给 matlab -batch 加超时（macOS 没有 timeout）或把它串进无头流水线"
  - "残留 MATLAB 进程占资源，要用 pgrep/pkill 按命令行模式定位并结束"
created: 2026-09-26
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:9f519245-57c3-44e4-83d6-692a29e61e62
last_verified: 2026-09-26
superseded_by: null
schema_version: 1
related: [macos-matlab-app-bundle-not-in-path, matlab-batch-awt-x11-warning-nonfatal, macos-no-timeout-command]
---

# matlab -batch 查 toolbox 许可本机实测 >240s 不返回：放后台并按命令行模式 pkill 清理

**主张**：在本机（macOS，MATLAB R2024a），用 `/Applications/MATLAB_R2024a.app/bin/matlab -batch "disp(version); disp(license('test','Signal_Toolbox'))"` 做版本/许可探针时，实测 240s 内没有完成，被工具转入后台后 MATLAB 包装进程仍存活，最后靠 `pkill` 才清掉。无头会话里不要把这类 `matlab -batch` 直接同步等结果——按后台任务跑、拿输出文件轮询，并在超时后主动清理残留进程。

**证据（切片命令 ↔ 结果）**：
- `timeout 180 /Applications/MATLAB_R2024a.app/bin/matlab -batch "disp(version); disp(license('test','Signal_Toolbox'))" 2>&1 | tail -5` → `(eval):1: command not found: timeout`（macOS 没有 timeout，这条根本没跑起来）。
- 去掉 `timeout` 重跑同一条 matlab 命令 → `Command did not complete within its 240s timeout and was moved to the background (ID: biy1yhh4x). Output is being written to …`。
- `pgrep -fl "MATLAB_R2024a"` → `22151 /bin/zsh -c source /Users/zodyne/.claude/shell-snapshots/…`（包装 shell 仍在）。
- `pkill -f "MATLAB_R2024a.app/bin/matlab -batch" ; pkill -f "MATLAB_R2024a.*disp\(version" ; sleep 1; pgrep -fl "MATLAB_R2024a" | grep -v pgrep | head -…` → 无输出，进程清干净。

**为什么 / 边界**：
- 本条只证明「这一次含 `license('test', …)` 的 -batch 探针在 240s 内没返回」，未定位根因（许可 checkout、首次启动冷缓存、与其它 MATLAB 实例互锁都可能）；不代表所有 `matlab -batch` 都这么慢——related 里另一条会话的 `-batch` 正常跑完过。
- 清理时用具体命令行模式（`MATLAB_R2024a.app/bin/matlab -batch`，或再补 `MATLAB_R2024a.*disp\(version`），不要裸 `pkill -f MATLAB_R2024a`，避免误杀其它会话的 MATLAB。
- 超时转后台后输出落在 `/private/tmp/claude-501/<项目slug>/<会话id>/tasks/<任务id>.output`，直接读它即可，不必重跑。
- MATLAB 可执行文件位置与 `which matlab` 为空的关系见 related；`-batch` 的 sun.awt.X11 stderr 告警非致命见 related；macOS 无 `timeout` 见 related。
