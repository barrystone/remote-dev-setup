#!/usr/bin/env bash
# 建立或接回 tmux 的 dev session，並在 session 存活期間阻止 Mac 睡眠。
# 沒有終端機（例如由 launchd 開機執行）時只建立 session，不 attach。
set -euo pipefail

SESSION="${1:-dev}"

if ! tmux has-session -t "$SESSION" 2>/dev/null; then
  # caffeinate -w 會綁定 tmux server 的 PID，tmux 結束時自動停止
  tmux new-session -d -s "$SESSION"
  caffeinate -dims -w "$(tmux display-message -p -t "$SESSION" '#{pid}')" &
fi

if [ -t 0 ]; then
  exec tmux attach -t "$SESSION"
fi
echo "dev session 就緒：tmux attach -t ${SESSION}"
