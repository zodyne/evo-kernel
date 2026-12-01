---
id: emacs-batch-does-not-load-doom-init
type: lesson
status: candidate
scope: global
domain: emacs-doom
tags: [emacs, doom, batch, init, diagnosis]
triggers:
  - "用 emacs --batch 脚本检查 Doom 是否加载/版本，得到 doom-start=nil、doom-version=nil"
  - "排查 Doom 启动失败时用 batch 跑诊断，拿到 nil 就怀疑 Doom 没装/配置坏了（失败信号）"
  - "要在不弹 GUI 的情况下验证 Doom init/early-init 能否加载"
  - "emacs --batch 的结果与 GUI 实测不一致，怀疑配置有问题"
created: 2026-10-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:4b21b2ad-5038-4f1a-a479-20e9b04dc643
last_verified: 2026-10-08
superseded_by: null
schema_version: 1
related: [doom-local-per-version-artifacts]
---

# emacs --batch 不加载用户 init：doom-start=nil 是预期，不能据此判定 Doom 坏了

**主张**：`emacs --batch` 不加载用户 init（`~/.config/emacs/early-init.el` / `init.el`），所以此时 `(featurep 'doom-start)`、`doom-version`、`build-dir` 全为 nil 是**预期结果**，不能作为「Doom 没装 / 配置坏了」的证据。要在无 GUI 下验证 Doom 能加载，必须显式带上 init：`emacs --batch -l ~/.config/emacs/early-init.el`（本机得到 `early ok`），或走 `emacs --debug-init` / GUI 启动（日志里能看到 `Loading .../lisp/doom.el`）。

**为什么**：`--batch` 隐含 `-q`（不跑 init 文件），它只是「无交互执行一段 elisp」的容器；而 Doom 的状态（doom-start、doom-version）全部由 init 过程建立。用 batch 做 Doom 诊断而不加 `-l`，等于在一个未加载任何配置的 Emacs 上问 Doom 的问题。

**证据（本会话命令 ↔ 结果）**：
- `emacs --batch --eval '(message "doom-start=%S doom-version=%S build-dir=%S" ...)'` → `doom-start=nil doom-version=nil build-dir=nil`。
- 同一会话 `emacs --batch -l ~/.config/emacs/early-init.el` → `plain ok ... early ok`（显式加载才能跑通）。
- `emacs --debug-init` → 日志出现 `Loading /Users/zodyne/.config/emacs/lisp/doom.el (source)...`（init 只在 GUI/调试路径被加载）。

**边界/反例**：`-l early-init.el` 只验证 early-init 这一段；要验证完整 Doom 启动仍需 `--debug-init` 或 GUI。脚本里 `-l` 的路径要写 DOOMDIR 对应的实际位置，不要想当然用 `~/.emacs.d`。
