#!/usr/bin/env bash
# Cài phần A: ~/.tmux.conf (true color, prefix C-a, mouse, copy-mode Mac, màu viền theo state).
# Idempotent: chèn block giữa 2 marker; chạy lại sẽ thay block cũ, KHÔNG đụng phần khác của file.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONF="$HOME/.tmux.conf"
BLOCK="$ROOT/assets/tmux.conf.block"
START="# >>> tmux-agent-setup (managed) >>>"
END="# <<< tmux-agent-setup (managed) <<<"

[ -f "$BLOCK" ] || { echo "ERROR: không thấy $BLOCK"; exit 1; }
touch "$CONF"
cp "$CONF" "$CONF.bak.$(date +%Y%m%d%H%M%S)"
echo "Backup: $CONF.bak.*"

# Gỡ block managed cũ (nếu có) giữa 2 marker
if grep -qF "$START" "$CONF"; then
  tmp="$(mktemp)"
  awk -v s="$START" -v e="$END" '
    $0==s {skip=1; next}
    skip && $0==e {skip=0; next}
    !skip {print}
  ' "$CONF" > "$tmp"
  mv "$tmp" "$CONF"
  echo "Đã gỡ block managed cũ."
fi

# Chèn block mới
{
  printf '\n%s\n' "$START"
  cat "$BLOCK"
  printf '%s\n' "$END"
} >> "$CONF"

echo "OK: cập nhật $CONF"
# Áp dụng ngay nếu tmux server đang chạy
if command -v tmux >/dev/null 2>&1 && tmux info >/dev/null 2>&1; then
  tmux source-file "$CONF" && echo "Đã reload tmux server đang chạy."
else
  echo "(tmux chưa chạy — sẽ áp dụng ở lần khởi động tmux tới)"
fi
