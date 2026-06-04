#!/usr/bin/env bash
# Cài phần B (Claude Code): copy hook scripts + merge khối hooks vào ~/.claude/settings.json.
# Idempotent: xoá group hook cũ của ta (theo tên script) rồi thêm lại; KHÔNG đụng hook khác.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HOOKS_DIR="$HOME/.claude/hooks"
SETTINGS="$HOME/.claude/settings.json"
FRAG="$ROOT/assets/claude-settings-hooks.json"

command -v jq >/dev/null 2>&1 || { echo "ERROR: cần 'jq' (brew install jq)"; exit 1; }

# 1) Copy hook scripts (executable)
mkdir -p "$HOOKS_DIR"
install -m 0755 "$ROOT/assets/claude-hooks/cc-tmux-state.sh" "$HOOKS_DIR/cc-tmux-state.sh"
install -m 0755 "$ROOT/assets/claude-hooks/notify-stop.sh"   "$HOOKS_DIR/notify-stop.sh"
echo "OK: cài hook scripts vào $HOOKS_DIR"

# 2) Merge hooks vào settings.json
[ -f "$SETTINGS" ] || echo '{}' > "$SETTINGS"
cp "$SETTINGS" "$SETTINGS.bak.$(date +%Y%m%d%H%M%S)"
echo "Backup: $SETTINGS.bak.*"

tmp="$(mktemp)"
jq --slurpfile f "$FRAG" '
  .hooks = (.hooks // {})
  | reduce ($f[0].hooks | to_entries[]) as $e (.;
      .hooks[$e.key] = (
        ((.hooks[$e.key] // [])
          # bỏ group cũ của ta (command tham chiếu cc-tmux-state.sh / notify-stop.sh)
          | map(select(((.hooks // []) | map(.command) | join(" ")) | test("cc-tmux-state\\.sh|notify-stop\\.sh") | not)))
        + $e.value
      )
    )
' "$SETTINGS" > "$tmp"

# Kiểm tra JSON hợp lệ trước khi ghi đè
jq -e . "$tmp" >/dev/null
mv "$tmp" "$SETTINGS"
echo "OK: merge hooks vào $SETTINGS"
echo "⚠️ Mở Claude Code và chạy /hooks 1 lần (hoặc restart) để nạp hook mới."
