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

## 安全注意

- SSH 只透過 Tailscale 內網連線，不對外開 port。
- 建議改用金鑰登入，並關閉密碼登入。
- 不要在無人看管時用 `--permission-mode bypassPermissions`。
