#!/bin/bash
# Intent: Ghi trạng thái agent (Claude Code / Codex) vào biến per-pane @cc_state của
# tmux để pane-border-style đổi màu viền theo state (running/waiting/done/idle).
# Must NOT làm agent fail; no-op nếu không chạy trong tmux. Luôn exit 0.
[ -n "$TMUX" ] || exit 0
command -v tmux >/dev/null 2>&1 || exit 0
[ -n "$TMUX_PANE" ] && tmux set -p -t "$TMUX_PANE" @cc_state "${1:-idle}" 2>/dev/null
tmux refresh-client 2>/dev/null
exit 0
