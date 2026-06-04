# tmux-agent-setup

Đóng gói để **mang sang máy macOS khác**: cấu hình tmux (mục A) + tích hợp "màu viền pane theo
trạng thái agent" và "notification khi xong lượt" cho **Claude Code** và **Codex** (mục B).

> Bản này **portable**: không hardcode đường dẫn theo user. Plugin Codex tự chứa script và dùng
> `${CLAUDE_PLUGIN_ROOT}`; phía Claude Code dùng `$HOME`. Chạy được trên mọi account macOS.

## Demo

Màu viền pane phản ánh trạng thái agent — liếc qua là biết pane nào đang chạy / chờ input / đã xong:

![Màu viền pane tmux theo trạng thái agent: running (vàng), waiting (cam), done (xám), focus (cyan)](docs/img/states.png)

| Viền | State | Khi nào |
|---|---|---|
| 🟡 Vàng (colour220) | `running` | Agent đang chạy (`UserPromptSubmit` / `PostToolUse`) |
| 🟠 Cam (colour208) | `waiting` | Chờ approve / input (`Notification` / `PermissionRequest`) |
| ⚫ Xám (colour240) | `done` / idle | Đã xong một lượt (`Stop`) |
| 🔵 Cyan (colour39) | focus | Pane đang chọn — luôn cyan, đè state |

---

## 1. Yêu cầu

- macOS + **iTerm2** (notification dùng escape sequence OSC 9 của iTerm2).
- **tmux** (`brew install tmux`) — bản hỗ trợ `allow-passthrough` (tmux ≥ 3.3).
- **jq** (`brew install jq`) — để merge `settings.json` của Claude Code.
- (Tuỳ chọn) **Claude Code** và/hoặc **Codex** CLI — script tự bỏ qua phần nào nếu CLI tương ứng không có.

---

## 2. Cài nhanh

```bash
cd tmux-agent-setup
chmod +x install.sh scripts/*.sh           # nếu cần
./install.sh                                # chạy cả 3 phần
```

Hoặc chạy **từng phần** (đỡ lỗi, dễ kiểm soát):

```bash
./install.sh tmux      # chỉ ~/.tmux.conf
./install.sh claude    # chỉ Claude Code hooks
./install.sh codex     # chỉ Codex plugin
# hoặc gọi trực tiếp: bash scripts/01-tmux.sh  v.v.
```

Mọi script **idempotent** (chạy lại không nhân đôi) và **tự backup** file trước khi sửa
(`~/.tmux.conf.bak.*`, `~/.claude/settings.json.bak.*`).

---

## 3. Sau khi chạy — 3 bước tay (không tự động được)

| # | Việc | Vì sao thủ công |
|---|------|------------------|
| 1 | Lần đầu iTerm2 bắn noti → macOS hỏi quyền **Notifications** → **Allow** | Quyền hệ thống |
| 2 | Mở **codex mới** → **Approve** trust hook `cc-tmux-state` | Codex bắt hook phải được tin cậy (tương tác) |
| 3 | Trong **Claude Code** chạy `/hooks` 1 lần (hoặc restart) | Reload cấu hình hook |

Nếu sửa lại `hooks.json` của Codex sau này → phải **re-trust** (hash đổi).

---

## 4. Những gì sẽ được cài (chi tiết)

### A. `~/.tmux.conf`  — `scripts/01-tmux.sh`
Chèn 1 block giữa 2 marker `# >>> tmux-agent-setup (managed) >>> / <<<`. Nội dung (`assets/tmux.conf.block`):

| Cấu hình | Ý nghĩa |
|---|---|
| `default-terminal` + `terminal-features ,*:RGB` + `terminal-overrides ...:RGB` | Giữ true color 24-bit trong tmux |
| `allow-passthrough on` | Cho OSC 9 (notification) đi xuyên tmux ra iTerm2 |
| `prefix C-a` (bỏ `C-b`) | Prefix Ctrl+a |
| `mouse on` | Scroll / chọn pane / resize bằng chuột |
| `base-index 1`, `pane-base-index 1`, `renumber-windows on` | Đánh số từ 1, dồn số khi đóng window |
| `mode-keys vi` + bind `v`/`y` + bind chuột | Copy mode vim + copy ra clipboard Mac (`pbcopy`) |
| `pane-active-border-style fg=colour39,bold` | Viền pane **đang focus** = cyan đậm |
| `pane-border-style #{?@cc_state ...}` | Viền pane khác đổi màu theo `@cc_state` |

**Màu theo state:** focus=cyan · running=vàng(220) · waiting=cam(208) · done/idle=xám(240).
Đổi màu: sửa số `colourNNN` trong block rồi chạy lại `./install.sh tmux`.

> ⚠️ Block được **append cuối file** nên ghi đè các option trùng tên ở phần trước (vd nếu máy
> đích đã set prefix khác). Đó là chủ ý để đồng bộ. Muốn giữ option cũ thì sửa block trước khi chạy.

### B1. Claude Code — `scripts/02-claude-hooks.sh`
- Copy 2 script vào `~/.claude/hooks/`:
  - `cc-tmux-state.sh <state>` — `tmux set -p @cc_state <state>` cho pane hiện tại (no-op ngoài tmux).
  - `notify-stop.sh` — bắn notification iTerm2 (OSC 9) gắn đúng session; trong tmux dùng pane-tty + passthrough; ngoài tmux hỏi iTerm2 tty qua AppleScript; fallback `osascript display notification`.
- Merge vào `~/.claude/settings.json` (giữ nguyên hook khác, chỉ thay group của ta):

| Event | Lệnh | → màu |
|---|---|---|
| `UserPromptSubmit` | `cc-tmux-state.sh running` | vàng |
| `Notification` | `cc-tmux-state.sh waiting` | cam |
| `Stop` | `notify-stop.sh` **và** `cc-tmux-state.sh done` | xám + noti |

### B2. Codex — `scripts/03-codex-plugin.sh`
- Copy plugin **portable** `assets/codex-plugin/` → `~/.codex-local/cc-tmux-mp/`
  (plugin chứa sẵn `scripts/cc-tmux-state.sh`, hooks.json dùng `${CLAUDE_PLUGIN_ROOT}`).
- Đăng ký: `codex plugin marketplace add ~/.codex-local/cc-tmux-mp` + `codex plugin add cc-tmux-state@cc-tmux-local`.
- Hooks Codex (Codex **không** có event `Notification`; "chờ input" = `PermissionRequest`):

| Event | Lệnh | → màu |
|---|---|---|
| `UserPromptSubmit` | running | vàng |
| `PermissionRequest` | waiting | cam |
| `PostToolUse` | running | vàng (reset sau khi approve) |
| `Stop` | done | xám |

> Codex chỉ hỗ trợ các event: `PreToolUse, PostToolUse, UserPromptSubmit, Stop, SessionStart, PermissionRequest`.

---

## 5. Kiểm tra

- tmux: `tmux show -g pane-border-style` và `tmux show -g allow-passthrough`.
- Trong 1 pane chạy agent: gõ prompt → viền **vàng**; xin approval → **cam**; xong → **xám**; pane focus → **cyan**.
- Notification: khi agent xong 1 lượt sẽ có popup; bấm vào → focus đúng cửa sổ/session.

---

## 6. Gỡ cài đặt

```bash
# tmux: xoá block giữa 2 marker trong ~/.tmux.conf (rồi tmux source-file ~/.tmux.conf)
# Claude: xoá 3 event hook trong ~/.claude/settings.json (hoặc khôi phục từ .bak.*)
rm -f ~/.claude/hooks/cc-tmux-state.sh ~/.claude/hooks/notify-stop.sh
# Codex:
codex plugin remove cc-tmux-state@cc-tmux-local
codex plugin marketplace remove cc-tmux-local
rm -rf ~/.codex-local/cc-tmux-mp
```

---

## 7. Cấu trúc thư mục

```
tmux-agent-setup/
├── README.md
├── install.sh                      # orchestrator (all|tmux|claude|codex)
├── scripts/
│   ├── 01-tmux.sh
│   ├── 02-claude-hooks.sh
│   └── 03-codex-plugin.sh
└── assets/
    ├── tmux.conf.block             # mục A (block managed)
    ├── claude-settings-hooks.json  # fragment merge vào settings.json
    ├── claude-hooks/
    │   ├── cc-tmux-state.sh
    │   └── notify-stop.sh
    └── codex-plugin/               # plugin portable (${CLAUDE_PLUGIN_ROOT})
        ├── .claude-plugin/marketplace.json
        └── plugins/cc-tmux-state/
            ├── .claude-plugin/plugin.json
            ├── hooks/hooks.json
            └── scripts/cc-tmux-state.sh
```
