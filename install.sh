#!/usr/bin/env bash
# Orchestrator: chạy lần lượt 3 phần. Có thể chạy riêng từng script trong scripts/ nếu muốn.
# Dùng:
#   ./install.sh           # chạy cả 3
#   ./install.sh tmux      # chỉ phần A (tmux.conf)
#   ./install.sh claude    # chỉ Claude Code hooks
#   ./install.sh codex     # chỉ Codex plugin
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
target="${1:-all}"

run() { echo; echo "=== $1 ==="; bash "$ROOT/scripts/$2"; }

case "$target" in
  tmux)   run "A. tmux.conf"        01-tmux.sh ;;
  claude) run "B1. Claude hooks"    02-claude-hooks.sh ;;
  codex)  run "B2. Codex plugin"    03-codex-plugin.sh ;;
  all)
    run "A. tmux.conf"     01-tmux.sh
    run "B1. Claude hooks" 02-claude-hooks.sh
    run "B2. Codex plugin" 03-codex-plugin.sh
    ;;
  *) echo "Unknown target: $target (dùng: all|tmux|claude|codex)"; exit 1 ;;
esac

cat <<'EOF'

============================================================
XONG phần tự động. 3 BƯỚC TAY CÒN LẠI (không script được):
  1) macOS: lần đầu iTerm2 bắn notification sẽ xin quyền Notifications -> Allow.
  2) Codex: mở phiên codex MỚI -> Approve trust cho hook cc-tmux-state.
  3) Claude Code: chạy /hooks 1 lần (hoặc restart) để nạp hook.
Xem README.md để hiểu chi tiết & cách gỡ.
============================================================
EOF
