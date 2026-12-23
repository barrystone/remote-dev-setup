#!/usr/bin/env bash
# 登入後由 launchd 執行：建立 dev session，並為 config/autostart-projects.txt 列出的專案啟動 Remote Control。
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LIST="$ROOT/config/autostart-projects.txt"
export PATH="/usr/local/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin"

echo "== $(date '+%F %T') autostart"

# 登入當下網路可能還沒好，最多等 60 秒（Remote Control 需要連線）
for _ in $(seq 1 30); do
  route -n get default >/dev/null 2>&1 && break
  sleep 2
done

"$ROOT/scripts/start-dev-session.sh" dev

[ -f "$LIST" ] || exit 0
while IFS= read -r line || [ -n "$line" ]; do
  line="${line%%#*}"
  read -r dir spawn <<<"$line"
  [ -n "${dir:-}" ] || continue
  dir="${dir/#\~/$HOME}"
  if [ ! -d "$dir" ]; then
    echo "略過（找不到目錄）：${dir}"
    continue
  fi
  RC_SPAWN="${spawn:-same-dir}" "$ROOT/scripts/start-remote-control.sh" "$dir" || echo "啟動失敗：${dir}"
done <"$LIST"
