---
id: mkdir-lock-path-non-directory-selfheal
type: lesson
status: validated
scope: global
domain: concurrency
tags: [lock, mkdir, background-job, daemon, self-heal, liveness]
triggers:
  - "用 mkdir 做排他锁的脚本/驱动器，启动后没有进程、PID 未落盘（失败信号）"
  - "锁路径存在但它是 0 字节普通文件而不是目录，mkdir 永远建不上锁"
  - "后台任务启动后 worker 数为 0、锁心跳不动，不确定是没起来还是被锁挡住（失败信号）"
  - "给锁实现区分『锁被合法持有』与『锁路径被非目录占用』两种状态"
  - "清理掉异常的锁路径文件后，驱动器才恢复启动"
created: 2026-10-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b1aa-8483-73b1-bdd8-c2cc6d20a4c5
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [lock-release-owner-pid-check, lock-heartbeat-long-job-mtime-stale, macos-no-setsid-background-launch-silently-fails]
---

# mkdir 锁的路径被普通文件占用时驱动器会永久起不来——要自愈 + 启动后验活

**主张**：以 `mkdir <lockdir>` 实现的排他锁，只有「锁被另一个实例合法持有」和「锁路径被同名普通文件占用」两种状态长得一样（mkdir 都失败），但处置完全相反：前者应退出等待，后者应清掉误建的文件（`[[ -e $LOCK && ! -d $LOCK ]] && rm -f "$LOCK"`）再建锁。缺这段自愈，一次误 `touch` 出来的 0 字节锁文件就能让驱动器**永久无法启动**；而启动侧若不验活，很容易把这次失败的启动当成成功。

**为什么**：`mkdir` 对已存在的普通文件同样报 `File exists`，实现里常见的 `mkdir "$LOCK" 2>/dev/null || exit 0` 会把「文件占用」误判成「有人持锁」，于是每次启动都退出、无人接管（smoke 断言把这个危害直接写成「未自愈→驱动会被永久挡住」）。另一种表现是锁心跳从不更新——因为根本没有持锁进程。判断依据要落在进程与锁路径的类型上，不是启动命令有没有报错。

**证据（2026-09-18，命令 ↔ 结果）**：
- 启动后验活：`驱动器 PID: 未起　锁: 无　worker(--slot) 进程数: 0　hermes -z 进程数: 0`——启动命令执行了，但什么都没起来。
- 修前锁状态：`ls -la ops/log` → `-rw-r--r--@ 1 zodyne staff 0 Sep 18 09:01 ops/log/.distill.lock`（0 字节**普通文件**；正常运行时它是目录，代码用 `cat ops/log/.distill.lock/pid` 拿持锁者）。
- smoke 断言先红后绿：`✗ L: 锁路径非目录 (未自愈→驱动会被永久挡住)` → 加自愈后 `✓ L: 锁路径被非目录占用时自愈`。
- `rm -f ops/log/.distill.lock` 清掉那个空文件并重启后，实例正常起来：`86143 86141 bash ./ops/bin/evo-distill.sh --max 48`。
- 修复提交：`5e51425 fix(驱动器): 锁路径被非目录占用时自愈`。

**反例 / 边界**：
- 「mkdir 失败就退出」在锁目录被别的实例合法持有时是正确行为，本条针对的是**失败原因没有区分**的实现。
- 自愈只该删**非目录**的锁路径；正常锁目录内的 pid/心跳文件要按持有者判活（见 `lock-release-owner-pid-check` / `lock-heartbeat-long-job-mtime-stale`），不能无脑 `rm -rf`。
- 启动验收不能只看「命令没报错」：PID / 锁心跳 / worker 数三件套至少查两样（同类启动假象见 `macos-no-setsid-background-launch-silently-fails`）。
