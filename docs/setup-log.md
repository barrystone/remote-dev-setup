# Setup Log

日期：2026-12-20

## 1. 初始檢查（唯讀）

| 項目 | 狀態 |
|---|---|
| 電源 | AC，100% |
| 睡眠 | `sleep 1`，目前靠 caffeinate 擋住 |
| womp | 已開 |
| tmux | 未安裝 |
| Tailscale | 未安裝 |
| SSH 遠端登入 | 未開（port 22 不通） |
| Homebrew / gh / Claude Code 2.1.311 | 已有 |

## 2. 安裝 tmux

`brew install tmux`（耗時超過 5 分鐘，轉到背景執行）

## 3. 待辦

- [ ] 安裝 Tailscale 並登入（需瀏覽器授權）
- [ ] `sudo pmset -c sleep 0`（需 sudo）
- [ ] 開啟遠端登入（需 sudo 或系統設定）
- [ ] SSH 改金鑰登入
- [ ] 手機端測試連線
