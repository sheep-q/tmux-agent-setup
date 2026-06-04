#!/usr/bin/env bash
# Cài phần B (Codex): copy plugin portable vào ~/.codex-local, đăng ký marketplace + plugin.
# Plugin self-contained (script nằm trong plugin, dùng ${CLAUDE_PLUGIN_ROOT}) -> không phụ thuộc home path.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$ROOT/assets/codex-plugin"
DEST="$HOME/.codex-local/cc-tmux-mp"

command -v codex >/dev/null 2>&1 || { echo "ERROR: chưa cài 'codex' CLI"; exit 1; }

# 1) Copy plugin tree
mkdir -p "$(dirname "$DEST")"
rm -rf "$DEST"
cp -R "$SRC" "$DEST"
chmod +x "$DEST/plugins/cc-tmux-state/scripts/cc-tmux-state.sh"
echo "OK: copy plugin portable -> $DEST"

# 2) Đăng ký marketplace + cài plugin (an toàn khi chạy lại)
codex plugin marketplace add "$DEST" || true
codex plugin add cc-tmux-state@cc-tmux-local || true

echo "OK: đăng ký marketplace 'cc-tmux-local' + plugin 'cc-tmux-state'"
echo "⚠️ Mở codex MỚI -> nó hỏi TRUST hook cc-tmux-state -> Approve."
