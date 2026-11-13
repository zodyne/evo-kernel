#!/usr/bin/env bash
# restore.sh — 把 evo↔Claude Code 的接入重新装回去（2026-11-13 退役时的反向操作）
#
# 退役时摘掉的是**四条通道**，恢复时同样要一条条补回：
#   1. ~/.claude/settings.json  三条 hook（UserPromptSubmit/SessionEnd/PreToolUse）
#   2. ~/.claude.json           project 级 `evo-kernel` MCP（brain/evo-mcp.py）
#   3. ~/.claude/CLAUDE.md      evo 使用段（claude-md-evo-section.md）
#   4. ~/.claude/CLAUDE.md      primer 块（由 `evo primer --install` 装，PRIMER_TARGETS 里须先加回该路径）
#
# 用法: ./restore.sh [--dry-run]
# 前置: ~/Dev/evo-kernel 仓库在位；bin/evo 可执行。
set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../../.." && pwd)"
PY="$(command -v /opt/homebrew/bin/python3.14 || command -v python3)"
DRY=0
[ "${1:-}" = "--dry-run" ] && DRY=1

echo "仓库: $ROOT"

# ── 1. hooks ──
SETTINGS="$HOME/.claude/settings.json"
if [ "$DRY" -eq 0 ]; then
  cp -p "$SETTINGS" "$SETTINGS.bak-$(date +%Y%m%d%H%M%S)-prerestore" 2>/dev/null || true
fi
"$PY" - "$SETTINGS" "$HERE/settings-hooks.snippet.json" "$ROOT" "$DRY" <<'PY'
import json, sys
settings_path, snippet_path, root, dry = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4] == '1'
snip = json.load(open(snippet_path, encoding='utf-8'))['hooks']
# 把 snippet 里的仓库路径改成实际 ROOT
snip = json.loads(json.dumps(snip).replace('/Users/zodyne/Dev/evo-kernel', root))
cur = json.load(open(settings_path, encoding='utf-8'))
cur.setdefault('hooks', {}).update(snip)
cur.setdefault('mcpServers', {})
if dry:
    print('  [dry-run] 将写入 hooks:', list(snip)); sys.exit(0)
open(settings_path, 'w', encoding='utf-8').write(json.dumps(cur, ensure_ascii=False, indent=2) + '\n')
print('  ✓ hooks 已写入', settings_path)
PY

# ── 2. project 级 MCP ──
CLAUDEJSON="$HOME/.claude.json"
if [ "$DRY" -eq 0 ]; then
  cp -p "$CLAUDEJSON" "$CLAUDEJSON.bak-$(date +%Y%m%d%H%M%S)-prerestore" 2>/dev/null || true
fi
"$PY" - "$CLAUDEJSON" "$HOME" "$DRY" <<'PY'
import json, sys
p, home, dry = sys.argv[1], sys.argv[2], sys.argv[3] == '1'
d = json.load(open(p, encoding='utf-8'))
proj = d.setdefault('projects', {}).setdefault(home, {})
mcp = proj.setdefault('mcpServers', {})
mcp['evo-kernel'] = {"type": "stdio", "command": "python3",
                     "args": [f"{home}/brain/evo-mcp.py"], "env": {}}
if dry:
    print('  [dry-run] 将写回 project MCP: evo-kernel'); sys.exit(0)
open(p, 'w', encoding='utf-8').write(json.dumps(d, ensure_ascii=False, indent=2) + '\n')
print('  ✓ project MCP 已写回 evo-kernel（另: 需把 primer 安装点加回 bin/evo 的 PRIMER_TARGETS）')
PY

# ── 3. CLAUDE.md 的 evo 使用段 ──
CM="$HOME/.claude/CLAUDE.md"
if [ "$DRY" -eq 0 ] && ! grep -q '^## Evo-Kernel' "$CM" 2>/dev/null; then
  cp -p "$CM" "$CM.bak-$(date +%Y%m%d%H%M%S)-prerestore" 2>/dev/null || true
  "$PY" - "$CM" "$HERE/claude-md-evo-section.md" <<'PY'
import sys, re
cm, src = sys.argv[1], sys.argv[2]
sec = open(src, encoding='utf-8').read()
sec = re.sub(r'^<!--.*?-->\n\n', '', sec, flags=re.S)
t = open(cm, encoding='utf-8').read()
head, sep, rest = t.partition('\n\n')
open(cm, 'w', encoding='utf-8').write(head + '\n\n' + sec + rest.lstrip('\n'))
print('  ✓ evo 使用段已回填到', cm)
PY
fi

echo
echo "剩余手工步骤:"
echo "  a) 把 ~/.claude/CLAUDE.md 加回 bin/evo 的 PRIMER_TARGETS，再跑 evo primer --install"
echo "  b) evo doctor 第 6 项应从「已退役」变回「残留挂载」WARN —— 需同时把判据翻回挂载确认"
echo "  c) 恢复后 Claude 会话会重新登记到 inbox/session-refs.jsonl（harness:\"claude\"）"
