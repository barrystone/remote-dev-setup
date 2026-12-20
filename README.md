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

## 使用

手機 SSH 進來後：

```sh
tmux attach -t dev || ./scripts/start-dev-session.sh
```

## 安全注意

- SSH 只透過 Tailscale 內網連線，不對外開 port。
- 建議改用金鑰登入，並關閉密碼登入。
