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

`brew install tmux`。這是 Intel Mac，沒有預編譯包，要從原始碼編譯 openssl@4，耗時超過 5 分鐘。結果：tmux 3.8a 安裝成功。

## 3. 睡眠設定

`sudo pmset -c sleep 0`（需 sudo，由使用者執行）。
驗證：`pmset -g custom` 顯示 AC Power 的 `sleep 0`（電池仍為 1）。

## 4. Tailscale

`brew install --cask tailscale` 需要 sudo，Claude 無法輸入密碼，改由使用者執行。
驗證：`/Applications/Tailscale.app` 與 `/usr/local/bin/tailscale` 存在，app 已啟動。
尚未登入：在 app 登入前，`tailscale status` 會卡住不回應。

## 5. SSH 遠端登入

使用者已執行 `sudo systemsetup -setremotelogin on`，但驗證時 port 22 仍不通。
可能原因：終端機沒有「完整磁碟取用權」，指令被擋。待用系統設定手動開啟或重查。

## 6. 待辦

- [x] 安裝 tmux
- [x] 睡眠改為接電源時不睡
- [x] 安裝 Tailscale
- [ ] Tailscale 登入（需瀏覽器授權）
- [ ] 開啟遠端登入並確認 port 22
- [ ] SSH 改金鑰登入
- [ ] 手機端測試連線
