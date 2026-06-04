#!/bin/bash
# Intent: Khi agent kết thúc một lượt (Stop hook), bắn notification GỐC iTerm2
# tới đúng session/cửa sổ đang chạy, để bấm vào notification sẽ focus đúng nó —
# hoạt động cả khi chạy thẳng iTerm2 lẫn khi chạy trong tmux (kể cả tmux -CC).
# Must NOT làm agent fail dù lỗi (luôn exit 0). Ngoài iTerm2 -> fallback osascript.

read -r -d '' input

cwd=$(printf '%s' "$input" | jq -r '.cwd // "."')
name=$(basename "$cwd")
msg="${name} — đã xong một lượt"

# GUID session iTerm2 nằm sau dấu ':' trong ITERM_SESSION_ID (kế thừa từ shell).
guid="${ITERM_SESSION_ID##*:}"

# --- Trường hợp 1: đang trong tmux ---
# Không dùng ITERM_SESSION_ID (bị stale trong tmux). Lấy pane tty trực tiếp từ tmux,
# gửi OSC 9 bọc trong tmux DCS passthrough -> tmux forward verbatim tới iTerm2 của
# đúng client đang attach. Trong tmux -CC, iTerm2 hiện noti native theo từng window.
if [ -n "$TMUX" ] && command -v tmux >/dev/null 2>&1; then
  tmux set -g allow-passthrough on 2>/dev/null
  pane_tty=$(tmux display-message -p -t "${TMUX_PANE:-}" '#{pane_tty}' 2>/dev/null)
  if [ -w "$pane_tty" ]; then
    printf '\033Ptmux;\033\033]9;%s\007\033\\' "$msg" > "$pane_tty" 2>/dev/null
    exit 0
  fi
fi

# --- Trường hợp 2: iTerm2 không tmux ---
# Hỏi iTerm2 tty của session theo GUID rồi ghi OSC 9 thẳng vào pty đó.
if [ -n "$guid" ] && [ "$TERM_PROGRAM" = "iTerm.app" ]; then
  tty=$(osascript -e 'on run argv' \
    -e 'tell application "iTerm2"' \
    -e 'repeat with w in windows' \
    -e 'repeat with t in tabs of w' \
    -e 'repeat with s in sessions of t' \
    -e 'if (id of s) is (item 1 of argv) then return tty of s' \
    -e 'end repeat' \
    -e 'end repeat' \
    -e 'end repeat' \
    -e 'end tell' \
    -e 'end run' "$guid" 2>/dev/null)
  if [ -w "$tty" ]; then
    printf '\033]9;%s\007' "$msg" > "$tty" 2>/dev/null
    exit 0
  fi
fi

# --- Trường hợp 3: fallback notification hệ thống (không click-focus) ---
osascript -e 'on run argv' \
  -e 'display notification "Đã xong một lượt" with title (item 1 of argv) sound name "Glass"' \
  -e 'end run' "Claude Code — ${name}" >/dev/null 2>&1

exit 0
