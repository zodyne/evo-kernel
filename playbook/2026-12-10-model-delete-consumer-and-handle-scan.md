---
id: model-delete-consumer-and-handle-scan
type: lesson
status: validated
scope: global
domain: disk-cleanup
tags: [cleanup, local-models, rg, pgrep, lsof, consumers]
triggers:
  - "要删除/清理本机的 gguf / hf 模型文件，先确认还有谁在用"
  - "模型文件删掉后某个编辑器功能静默失效（失败信号：没先扫消费方）"
  - "找模型消费方：配置里只有路径字符串，没有注册表可查"
  - "删模型前想确认 llama-server / whisper 之类进程没占着文件"
created: 2026-12-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23549-379a-7195-9fd2-47ce3ba713ad
last_verified: 2026-12-10
superseded_by: null
schema_version: 1
related: [config-symlink-reference-scan-before-delete, residue-cleanup-runtime-vs-data-vs-references]
---

# 删本机模型前先 rg 找消费方、pgrep/lsof 查占用：消费方常不在模型目录旁边

**主张**：删模型文件前做两步取证——① `rg` 在配置/插件/skill/包缓存里搜模型路径关键词（`qwen` / `llama` / `whisper` / `serve.sh` / 端口号），② `pgrep -fl <server>` 与 `lsof <模型文件>` 确认没有进程持有。本会话靠 `rg -l -i "8080|qwen|llama" ~/.config/nvim …` 命中 `lua/codelens/init.lua`，才在删掉 `~/models/Qwen….gguf` 后给该插件补了缺模型降级；npx 缓存里的 hyperframes 也在 `dist/skills/media-use/scripts/lib/local-models.mjs:79` 引用 faster-whisper。消费方不会出现在模型目录里，也没有注册表。

**为什么**：模型只被"路径字符串"引用（插件配置、skill 脚本、包内注释），不搜就删会让功能静默失效，事后只能凭印象排查；对正在被 mmap 的文件 `rm` 虽能成功，但进程行为会变成半坏状态，先查占用可以避免"删了但没释放/还在跑"的误判。

**边界 / 反例**：

- `pgrep -f llama-server` 按进程名匹配，server 改名/换启动方式就漏；要对具体文件跑 `lsof`，对大目录用 `lsof +D`。
- 别把 `~/.cache`、家目录整树递归进 rg（会触发 bash-guard 的"递归扫描代价失控"）；按 `~/.config/nvim`、`~/.agents/skills`、`~/.npm/_npx/*/node_modules/<pkg>` 定向扫。
- 找到消费方不等于不能删：可以删模型、同时给消费方加显式停用/降级（见 related）。

**证据**（session 01a23549 切片，命令 ↔ 结果）：

- `rg -l -i "8080|qwen|llama" ~/.config/nvim ~/.config/zed ~/.vscode ~/Library/Application\ Support/Co…` ↳ `/Users/zodyne/.config/nvim/lua/codelens/init.lua`
- `cat ~/.config/nvim/lua/plugins/codelens.lua` ↳ `-- 本地插件：lua/codelens/。读代码时按 <leader>k…需要本机模型服务在跑：~/models/serve.sh`
- `cd ~/.npm/_npx/702923228c2ce1e6/node_modules/hyperframes && rg -n -i "Systran|faster-whisper|faster_whisper" …` ↳ `./dist/skills/media-use/scripts/lib/local-models.mjs:79: wordTimestamps: "native", // faster-whisper + wav2vec2 for…`
- 删除前：`pgrep -fl llama-server >/dev/null 2>&1 && echo "警告：llama-server 仍在运行" || echo "确认：无进程占用"` ↳ `确认：无进程占用`
