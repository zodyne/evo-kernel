---
id: pi-tui-editor-footer-slot-conflict
type: lesson
status: validated
scope: global
domain: pi-harness
tags: [pi, tui, extension, setEditorComponent, setFooter, pi-cc-extensions, slot-conflict, upgrade]
triggers:
  - "pi 升级后自己扩展的自绘输入框 / footer 不见或被换成别家样式（失败信号：界面没变或变样）"
  - "同时装了 claude-ui 与 pi-cc-extensions 这类都改编辑器/底栏的扩展，分不清谁在渲染"
  - "pi --verbose 的 [Extensions] 列表里有自己的扩展，但 setEditorComponent / setFooter 看起来没生效（失败信号）"
  - "要给 pi-cc-extensions 关掉默认的 ❯ 输入框或自定义 footer"
  - "升级 pi 后新版本扩展包默认开启的 UI 接管项把旧扩展顶掉"
created: 2026-12-01
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23090-921a-766c-8291-49070f034fdc
last_verified: 2026-12-01
superseded_by: null
schema_version: 1
related: [pi-status-area-widget-multi-source-attribution, pi-extension-off-suffix-not-disable]
---

# 编辑器 / footer 是单插槽：升级后 pi-cc-extensions 的 session_start 会把你的自绘 UI 顶掉

## 主张

pi 的 `setEditorComponent` / `setFooter` 是全局单插槽。`pi-cc-extensions` 升级到 1.0.24 后新增了 `feature/shell/prompt-editor.ts`（`❯` 提示符，继承 `CustomEditor`）与自定义 footer，并在 `session_start` 里接管这两个插槽；其配置默认开启（`config.ts:175` 的 `enableEditorPrefix: true`；`enableCustomFooter` 同在 175-176 这段默认值里，具体值在切片中被截断）。于是自己的 claude-ui 扩展即使已加载，无边框 `❯ ` 输入框和单行 footer 也不会出现。修法不是改自己的渲染代码，而是在 ccstyle 的全局配置里把 `enableEditorPrefix` / `enableCustomFooter` 置 `false`，再重启 pi 或 `/reload`。

## 证据（本会话切片，命令 ↔ 结果）

- 竞争关系写在自家源码注释里：`rg -n "setEditorComponent|setFooter|setHeader" --glob '*.ts' ~/.pi/agent/extensions` → `./claude-ui/index.ts:12: * header banner ❌ 未生效（ccstyle setHeader）不恢复`。
- 目标形态：`cat ~/.pi/agent/extensions/claude-ui/README.md` → “`claude-look` 里**实际生效**的那几件 UI，单独保留的一包：无边框 `❯ ` 输入框 + 单行 footer + 自绘 working 行。”
- 根因（本会话写下的排查结论）：`sed -n '40,80p' README` → “扩展本身正常加载（`pi --verbose` 的 `[Extensions]` 列表里有 `claude-ui`）。**根因**：`pi-cc-extensions` 1.0.24 新增了 `feature/shell/prompt-`…”（截断）。
- 对方默认值：`rg -n "enableEditorPrefix|enableCustomFooter" config/config.ts` → `86: enableEditorPrefix: boolean; 87: enableCustomFooter: boolean; 175: enableEditorPrefix: true, 176: enableCustomFooter…`。
- 修法与效果：先确认 `~/.pi/agent/pi-cc-extensions.json` 不存在（`ls` 报 No such file），随后写入 `{"enableEditorPrefix": false, "enableCustomFooter": false}`；README 复述：“关掉 ccstyle 的这两项后，它的 `session_start` 不再占编辑器…”。
- 两态抓屏对照：改前 tmux 抓屏是横线包住的输入区（`──────…`），改后同一抓屏变成单行 `❯  awr2e44p-main … deepseek-v4-…`，并且 working 行出现 `✢ Conjuring… (4s · ↑ 0 tokens · esc to interrupt)`（claude-ui 的 `↑` 风格）。
- 版本旁证：`pi-cc-extensions/package.json` 为 `1.0.24`；包目录 mtime 是 `Dec 1 15:45`，与本次会话开始同刻（会话文件 `07-45-10Z`），符合“刚更新完 pi 就出现”的时间线。

## 边界 / 反例

- 只对“抢同一插槽”成立。不是所有部件都该抢回来：README 明确 header / compact-thinking / 工具渲染器仍归 ccstyle。
- 无该配置文件时走默认值（默认开启），所以“我没配过”不等于没生效——这正是本会话的误判起点。
- 切片里配置文件的完整路径被截断到 `~/.pi/agent/pi-cc-ex…`；复用前先 `ls` 确认实际文件名，别照抄一个不存在的路径。
- 判据是“两态抓屏差异”，不是“我改了扩展源码所以应该生效”；`[Extensions]` 列表只证明加载，不证明拿到插槽。
