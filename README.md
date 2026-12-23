# remote-dev-setup

讓這台 Mac 不關機、不斷 session，並能從手機遠端操控 Claude Code 做開發。

## 架構

```
手機 (Termius/Blink 或 Claude app)
   │  Tailscale 私網
   ▼
Mac：SSH → tmux session (claude) ；caffeinate / pmset 保持不睡
```

## 內容

- [`docs/setup-log.md`](docs/setup-log.md)：實際操作過程紀錄
- [`scripts/`](scripts/)：可重複使用的腳本
  - `start-dev-session.sh`：建立或接回 tmux 的 `dev` session，並保持不睡
  - `start-remote-control.sh`：在 tmux 裡啟動 `claude remote-control`，並用 caffeinate 保持不睡
  - `autostart.sh` / `install-autostart.sh`：登入後自動重建 session（LaunchAgent）
- [`config/`](config/)：自動啟動清單、sshd 設定

## 使用

手機 SSH 進來後：

```sh
tmux attach -t dev || ./scripts/start-dev-session.sh
```

### Remote Control（用手機 Claude app 操作）

```sh
./scripts/start-remote-control.sh ~/projects/my-app          # 預設 session 名稱 = 資料夾名
RC_SPAWN=worktree ./scripts/start-remote-control.sh ~/projects/my-app   # 每個手機 session 用獨立 worktree
```

啟動後在手機 Claude app 或 claude.ai/code 選這個 session。程序放在 tmux 的 `rc-<名稱>` session 裡，
斷線不會中止；要看輸出用 `tmux attach -t rc-<名稱>`。

| 情境 | 建議 |
|---|---|
| 日常下指令、看進度、核准 | Remote Control |
| Claude 卡住、要跑 git/brew、看 log | SSH + tmux |

## 開機自動恢復

```sh
./scripts/install-autostart.sh              # 安裝 LaunchAgent（--uninstall 移除）
```

登入後自動建立 `dev` session，並為 `config/autostart-projects.txt` 裡的專案啟動 Remote Control。
log 在 `~/Library/Logs/remote-dev-autostart.log`。

限制：
- FileVault 開著，重開機後要有人在 Mac 前輸入密碼，Tailscale/SSH 才會起來。
  預期要重開時改用 `sudo fdesetup authrestart`，可跳過下一次解鎖。
- 蓋上筆電會睡（`pmset sleep 0` 擋不住），要外接螢幕或保持開蓋。

## 安全注意

- SSH 只透過 Tailscale 內網連線，不對外開 port。
- 已用金鑰登入（Termius）。關閉密碼登入：
  `sudo cp config/sshd-nopassword.conf /etc/ssh/sshd_config.d/200-nopassword.conf`
- 不要在無人看管時用 `--permission-mode bypassPermissions`。
