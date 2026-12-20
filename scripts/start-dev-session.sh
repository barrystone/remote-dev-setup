#!/usr/bin/env bash
# 建立或接回 tmux 的 dev session，並在 session 存活期間阻止 Mac 睡眠。
set -euo pipefail

SESSION="${1:-dev}"

if tmux has-session -t "$SESSION" 2>/dev/null; then
  exec tmux attach -t "$SESSION"
fi

# caffeinate -w 會綁定 tmux server 的 PID，tmux 結束時自動停止
tmux new-session -d -s "$SESSION"
caffeinate -dims -w "$(tmux display-message -p -t "$SESSION" '#{pid}')" &
exec tmux attach -t "$SESSION"
