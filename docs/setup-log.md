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
登入前 `tailscale status` 會卡住不回應；登入後正常。
驗證：Mac 的 Tailscale IP 為 100.x.x.x（已遮蔽），手機（Android）已在同一個 tailnet 中。
注意：macOS 沒有 `timeout` 指令，要限制時間可用 `perl -e 'alarm 10; exec @ARGV' <cmd>`。

## 5. SSH 遠端登入

使用者先執行 `sudo systemsetup -setremotelogin on`，但 port 22 仍不通（可能是終端機沒有「完整磁碟取用權」）。
改在 系統設定 → 一般 → 共享 手動打開「遠端登入」後生效。
驗證：`nc -z localhost 22` 成功。

## 6. 搬移專案與 Claude 歷史

`~/Documents` 底下受 macOS TCC 保護，SSH 連進來會出現 `Operation not permitted`。
解法：把 2026 年有動過的專案移到 `~/projects`，並同步改名 `~/.claude/projects/` 內的歷史資料夾
與 `~/.claude.json` 內的路徑。
踩雷：歷史資料夾名稱開頭是 `-`，`cp` 會把它當選項，要加 `./` 前綴。

## 7. Remote Control

新增 `scripts/start-remote-control.sh`。測試時用假的 `claude` 驗證 tmux 建立、重複執行、`--spawn` 參數。
踩雷：訊息裡 `$VAR` 後面緊接全形括號，bash 會把括號當成變數名稱的一部分（`unbound variable`），變數要寫成 `${VAR}`。

## 8. 重開機後 session 消失（2026-12-21）

12/21 早上 Mac 重開，tmux 的 `dev` 與 `rc-*` session 全部消失，也沒有任何 caffeinate 在跑。
解法：新增 `scripts/autostart.sh` 與 LaunchAgent（`scripts/install-autostart.sh`），登入後自動重建。
`start-dev-session.sh` 改成沒有終端機時只建立 session、不 attach。
踩雷：launchd 預設會在腳本結束時殺掉整個 process group，背景的 caffeinate 會跟著死，plist 要加 `AbandonProcessGroup`。
驗證：安裝後 `dev` session 建立，caffeinate 綁定 tmux server 存活；用假的 `claude` 測過專案清單解析。
限制：FileVault 開著，重開後要先在 Mac 前解鎖，自動恢復才會跑。

## 9. SSH 金鑰

`~/.ssh/authorized_keys` 已有 手機 Termius的 ed25519 金鑰（12/20 加入）。
但 sshd 沒設定 `PasswordAuthentication no`，macOS 預設仍允許密碼登入。
關閉方式見 `config/sshd-nopassword.conf`（需 sudo，由使用者執行）。

## 10. 待辦

- [x] 安裝 tmux
- [x] 睡眠改為接電源時不睡
- [x] 安裝 Tailscale
- [x] Tailscale 登入（Mac 與手機）
- [x] 開啟遠端登入並確認 port 22
- [x] SSH 加入金鑰（Termius）
- [ ] 關閉 SSH 密碼登入
- [x] 手機端測試連線（Android 經 Tailscale SSH 連入，tmux dev session 運作中，Claude Code `/login` 成功）
- [x] 登入後自動重建 tmux session
- [ ] 在 `config/autostart-projects.txt` 填入要自動啟動 Remote Control 的專案
