---
id: pi-tui-ab-verify-nested-pi-in-tmux
type: lesson
status: validated
scope: global
domain: pi-harness
tags: [pi, tui, tmux, capture-pane, ab-test, verification, nested-process]
triggers:
  - "改了 pi 扩展的 TUI 渲染，想验证屏幕上到底变了没有"
  - "只想看一次 pi 界面效果，不想污染当前会话 / 当前终端"
  - "要 A/B 对比两个配置下的 pi 界面差异"
  - "pi TUI 在真实终端宽高下错位 / 截断，需要抓屏量宽度"
created: 2026-12-01
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23090-921a-766c-8291-49070f034fdc
last_verified: 2026-12-01
superseded_by: null
schema_version: 1
related: [nvim-render-verify-via-tmux-capture-pane, pil-row-scan-verifies-terminal-render]
---

# 验证 pi TUI 改动：固定尺寸 tmux 里起一个独立 pi 实例，两态各抓一次屏

## 主张

改 pi 的 TUI（扩展自绘编辑器 / footer / working 行）时，用 tmux 起一个**独立**的 pi 实例做真机 A/B：`tmux new-session -d -s <name> -x 120 -y 40 "env -u PI_SESSION_FILE -u PI_SESSION_ID -u PI_MODEL … pi"`，用 `tmux capture-pane -p -t <name> -S -300` 取含滚回的屏幕文本，`send-keys` 驱动交互，跑完 `kill-session`。每次只改一个变量（配置文件 / 扩展代码），两态各抓一次再下结论。

## 证据（本会话切片，命令 ↔ 结果）

- 当前进程确实带着会话级 `PI_*` 环境：`env | grep -i '^PI_'` → `PI_MODEL=deepseek-v4-flash PI_CODING_AGENT=true PI_SESSION_FILE=/Users/zodyne/.pi/agent/sessions/…`；随后起嵌套实例时用 `env -u PI_SESSION_FILE -u PI_SESSION_ID -u PI_MODEL …` 清掉这几项。
- 固定尺寸启动：`tmux new-session -d -s tui-check -x 120 -y 40 "env -u … pi …"`；抓屏 `-S -200 | head -40` 拿到启动画面：`██████ pi v1.7.0 … escape interrupt · ctrl+c/ctrl+d clear/exit · / commands · ! bash · ctrl+o more`。
- 同法验证交互与滚回：`send-keys C-o` 后 `capture-pane -p -S -300` → `Showing detailed transcript · esc/q to exit · ctrl+o to toggle · j/k scroll`；结束时 `C-c` / `C-d` 退出，pane 消失（`can't find pane: tui-check`），再 `kill-session` 兜底。
- A/B 两态抓屏：改配置前是横线包住的输入区（`────────…`），改后同一抓屏是单行 `❯  awr2e44p-main … deepseek-v4-…` 并出现 `✢ Conjuring… (4s · ↑ 0 tokens · esc to interrupt)` —— 差异直接落在文本上，可引用。
- 纯文本抓屏不含颜色：`tui-ansi` 段的抓屏是 `=== plain ===    ❯ hello world  awr2e44p-main …`，没有 SGR 序列；判配色要另抓 ANSI（本会话另用 python 打印主题颜色值做对照）。

## 边界 / 反例

- `capture-pane` 给的是终端渲染后的**文本**，不是像素也不是原始字节流；颜色、字重、光标位置都可能丢。
- 嵌套 pi 是真实会话：会读同一份 `~/.pi/agent` 配置、可能生成自己的 session/log；A/B 时务必先把两态的配置文件准备好，否则抓到的差异可能来自别处的残留配置。
- 清 `PI_*` 是本会话的既有做法，切片没有留下“不清会怎样”的对照，所以本条不断言每个变量都必需；复用前按需保留（例如别把 pi 运行必需的变量一并清掉）。
- 抓屏宽度由 `-x/-y` 决定，只对固定尺寸成立；要复现用户窗口问题，先量真实窗口再设同样的 `-x/-y`。
