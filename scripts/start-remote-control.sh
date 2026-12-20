#!/usr/bin/env bash
# 在 tmux 裡啟動 claude remote-control，並用 caffeinate 讓 Mac 在它執行期間不睡眠。
# 用法：start-remote-control.sh [專案目錄] [session 名稱]
#   RC_SPAWN=worktree  手機每開新 session 就用獨立 git worktree（專案需為 git repo）
#   CLAUDE_BIN=...     指定 claude 執行檔（預設 claude）
set -euo pipefail

DIR="$(cd "${1:-$PWD}" && pwd)"
NAME="${2:-$(basename "$DIR")}"
SPAWN="${RC_SPAWN:-same-dir}"
CLAUDE_BIN="${CLAUDE_BIN:-claude}"
# tmux session 名稱不能含 . 或 :
TMUX_SESSION="rc-${NAME//[.:]/-}"

if ! tmux has-session -t "$TMUX_SESSION" 2>/dev/null; then
  # remain-on-exit：claude 異常結束時保留畫面，才看得到錯誤訊息
  tmux new-session -d -s "$TMUX_SESSION" -c "$DIR" \
    caffeinate -dims "$CLAUDE_BIN" remote-control --name "$NAME" --spawn "$SPAWN" \; \
    set-option -t "$TMUX_SESSION" remain-on-exit on
  echo "已啟動 tmux session：${TMUX_SESSION}（專案：${DIR}，spawn：${SPAWN}）"
else
  echo "tmux session 已存在：${TMUX_SESSION}"
fi

if [ -t 0 ]; then
  exec tmux attach -t "$TMUX_SESSION"
fi
echo "查看：tmux attach -t ${TMUX_SESSION}"
