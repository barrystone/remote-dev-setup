# remote-dev-setup

[English](README.md) | 繁體中文

讓一台 Mac 保持開機、session 不中斷，並能從手機遠端操控 Claude Code 做開發。

> **平台**：這是在 **Intel Mac**（macOS）上實際操作的範例。Apple Silicon 的步驟相同，只是 Homebrew 在 `/opt/homebrew`，tmux 有預編譯包、幾秒就裝好。Windows 的概念一樣但工具不同，見[Windows 怎麼做](#windows-怎麼做)。

## 架構

```
手機 (Termius/Blink 或 Claude app)
   │  Tailscale 私網（WireGuard 加密，不對外開 port）
   ▼
Mac：SSH → tmux session ；claude remote-control ；caffeinate / pmset 保持不睡
```

兩條路並存：

| 路徑 | 怎麼連 | 適合 |
|---|---|---|
| Remote Control | 手機 Claude app 或 claude.ai/code 選 session | 日常下指令、看進度、核准權限 |
| SSH + tmux | 手機 SSH app 經 Tailscale 連入 | Claude 卡住、跑 git/brew、看 log、重啟服務 |

## 這種做法的好處與壞處

### 好處

- **用的是自己的開發環境**：本機的檔案、git 設定、憑證、已安裝工具、本地資料庫都直接可用，不必在雲端重建。
- **不中斷**：工作跑在 tmux 裡，手機斷線、切 app、換網路都不會中止，連回來就能接著看。
- **安全面小**：SSH 只在 Tailscale 私網裡可見，路由器不開 port，公網掃描不到。
- **幾乎零成本**：用現有的 Mac，Tailscale 個人方案免費，不需要租雲端主機。
- **手機友善**：Remote Control 用聊天介面操作，比在手機上打終端機指令輕鬆很多。
- **人不在也能繼續跑**：長時間任務（建置、測試、重構）交給 Claude 跑，外出時用手機看進度、核准下一步。

### 壞處

- **Mac 必須一直開著**：要插電、不能蓋上螢幕（`pmset sleep 0` 擋不住蓋上就睡），耗電，電池長期維持滿電也會加速老化。
- **重開機後要人在現場**：FileVault 開著時，重開後要先在 Mac 前輸入密碼解鎖，Tailscale 和 SSH 才會起來。macOS 自動更新、停電都可能讓你一整天連不回來。
- **只有一台機器**：Mac 當機、斷網或沒電，遠端就完全斷掉，沒有備援。
- **macOS 權限限制（TCC）**：從 SSH 啟動的程序讀不到 `~/Documents`、`~/Desktop`，也沒有螢幕錄製權限，專案要搬到 `~/projects` 這類位置。
- **手機就是鑰匙**：手機上有 SSH 金鑰和 Claude 登入狀態，手機遺失就等於 Mac 的門被打開。手機要上鎖，必要時到 Tailscale 後台撤銷這台裝置。
- **Claude 以你的身分執行**：無人看管時它能動到你所有的檔案和憑證，不要開 `bypassPermissions`。
- **手機操作 SSH 很辛苦**：小螢幕、軟鍵盤，只適合救急，不適合長時間開發。
- **需要網路**：Remote Control 要連 Anthropic 的服務，Mac 和手機都要有網路。

### 跟其他做法比較

| 做法 | 優點 | 缺點 |
|---|---|---|
| **本專案（Tailscale + SSH/tmux + Remote Control）** | 本機環境、免費、安全面小 | Mac 要一直開著，重開機要人解鎖 |
| 雲端版 Claude Code（claude.ai/code） | 不需要自己的機器，隨時可用 | 碰不到本機檔案、本地服務與憑證 |
| 遠端桌面（VNC、Chrome 遠端桌面） | 看得到完整圖形介面 | 手機上卡、耗流量，操作不便 |
| 路由器開 port 讓 SSH 對外 | 不用裝 Tailscale | 會被全網掃描暴力破解，不建議 |
| 雲端 VM / Codespaces | 永遠開著，不怕停電 | 要付費，環境要重建，資料放在雲端 |

## 從零設定步驟

以下指令有些需要 `sudo`，要自己在 Mac 上輸入密碼。實際操作紀錄見 [`docs/setup-log.md`](docs/setup-log.md)。

### 1. 接電源時不睡眠

```sh
sudo pmset -c sleep 0          # -c = 只改接電源時，用電池時照常睡眠
pmset -g custom                # 確認 AC Power 底下是 sleep 0
```

另外到「系統設定 → 電池 → 選項」打開「網路存取時喚醒」。筆電要保持開蓋，或接外接螢幕。

### 2. 安裝 tmux

```sh
brew install tmux
```

Intel Mac 沒有預編譯包，會從原始碼編譯，可能要 5 分鐘以上。

### 3. Tailscale（Mac 和手機）

```sh
brew install --cask tailscale  # 需要 sudo
```

打開 Tailscale app 登入，手機也安裝 Tailscale、登入同一個帳號。確認：

```sh
tailscale status               # 看得到 Mac 和手機，Mac 會有 100.x.x.x 的 IP
```

（登入前 `tailscale status` 會卡住不回應，這是正常的。）

### 4. 開啟 SSH 並改成只用金鑰登入

1. 「系統設定 → 一般 → 共享」打開「遠端登入」（用 `systemsetup -setremotelogin on` 可能因為缺少完整磁碟取用權而沒生效）。
2. 確認：`nc -z localhost 22`
3. 在手機 SSH app（Termius / Blink）產生 ed25519 金鑰，把公鑰加到 Mac 的 `~/.ssh/authorized_keys`。
4. 手機用金鑰連線成功後，再關閉密碼登入：
   ```sh
   sudo cp config/sshd-nopassword.conf /etc/ssh/sshd_config.d/200-nopassword.conf
   ```
   **順序很重要**：確認金鑰可以登入之後才關密碼，否則會把自己鎖在外面。

### 5. 把專案移出 `~/Documents`

`~/Documents`、`~/Desktop` 受 macOS TCC 保護，SSH 連進來會出現 `Operation not permitted`。把專案移到 `~/projects`。
如果想保留 Claude Code 的對話歷史，要同步改名 `~/.claude/projects/` 裡的資料夾，以及 `~/.claude.json` 裡的路徑（先備份）。
資料夾名稱開頭是 `-`，`cp` / `mv` 時要加 `./` 前綴。

### 6. 啟動 session

```sh
./scripts/start-dev-session.sh                              # 一般用的 tmux dev session
./scripts/start-remote-control.sh ~/projects/my-app          # Remote Control，session 名稱 = 資料夾名
RC_SPAWN=worktree ./scripts/start-remote-control.sh ~/projects/my-app   # 每個手機 session 用獨立 git worktree
```

兩個腳本都會用 `caffeinate` 綁住程序，在它們執行期間 Mac 不會睡眠。

### 7. 登入後自動恢復

1. 在 `config/autostart-projects.txt` 填入要自動啟動 Remote Control 的專案。
2. 安裝 LaunchAgent：
   ```sh
   ./scripts/install-autostart.sh              # --uninstall 移除
   ```

登入後會自動建立 `dev` session，並為清單裡的專案啟動 Remote Control。log 在 `~/Library/Logs/remote-dev-autostart.log`。

### 8. 手機端測試

1. 手機開 Tailscale → SSH 連到 Mac 的 Tailscale IP → `tmux attach -t dev`
2. 手機 Claude app 或 claude.ai/code → 選 Mac 上的 session，送一個指令試試看

## Windows 怎麼做

這個 repo 的腳本只能在 macOS 用（`pmset`、`caffeinate`、launchd）。在 Windows 上同樣的架構對應如下：

| 元件 | macOS（本專案） | Windows |
|---|---|---|
| 私網 | Tailscale | Tailscale（相同，以服務執行） |
| SSH 伺服器 | 遠端登入 | OpenSSH Server（選用功能） |
| 不中斷的 session | tmux | WSL2 裡的 tmux |
| Claude Code | 原生 | 裝在 WSL2 裡（tmux 和 Claude 放在同一處） |
| 保持不睡 | `pmset` + `caffeinate` | `powercfg` 或 PowerToys Awake |
| 登入後自動恢復 | LaunchAgent | 工作排程器（觸發條件：登入時） |

步驟（用系統管理員身分開 PowerShell）：

1. **接電源時不睡眠**：
   ```powershell
   powercfg /change standby-timeout-ac 0
   powercfg /change hibernate-timeout-ac 0
   ```
   到「控制台 → 電源選項 → 選擇闔上螢幕時的行為」，「接上電源」設為「不執行任何動作」。跟 Mac 不同，Windows 筆電蓋上也能繼續跑。
2. **安裝 Tailscale**：從 tailscale.com 下載安裝，登入和手機相同的帳號。
3. **開啟 SSH**：
   ```powershell
   Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0
   Set-Service -Name sshd -StartupType Automatic
   Start-Service sshd
   ```
   踩雷：帳號是系統管理員時，公鑰要放在 `C:\ProgramData\ssh\administrators_authorized_keys`，不是 `~\.ssh\authorized_keys`。金鑰登入成功後，在 `C:\ProgramData\ssh\sshd_config` 設 `PasswordAuthentication no`，再執行 `Restart-Service sshd`。
4. **安裝 WSL2**：`wsl --install`，進 Ubuntu 後安裝 tmux（`sudo apt install tmux`）和 Claude Code。專案放在 Linux 檔案系統（`~/projects`），不要放 `/mnt/c`，那裡慢很多。
5. **手機連線**：SSH 到電腦的 Tailscale IP，再執行 `wsl -e tmux new -A -s dev`。
6. **登入後自動恢復**：在工作排程器建立「登入時」觸發的工作，執行 `wsl -e tmux new -d -s dev`。

Windows 特有的取捨：

- **比較好**：可以蓋上筆電繼續跑；BitLocker 用 TPM（沒設開機 PIN）時，重開機不用人在現場，Tailscale 和 sshd 在登入前就會啟動。
- **比較差**：Windows Update 會自己重開機（要設使用時段或暫停更新）；WSL 和 tmux 要登入後才會起來；Windows 加 WSL 兩層，路徑、網路、權限都有兩套。

## 日常使用

```sh
tmux attach -t dev || ./scripts/start-dev-session.sh    # SSH 進來後
tmux attach -t rc-<名稱>                                 # 看 Remote Control 的輸出
```

Remote Control 的程序在 tmux 的 `rc-<名稱>` session 裡，斷線也不會中止。

## 限制

- FileVault 開著時，重開機後要有人在 Mac 前解鎖，自動恢復才會執行。預期要重開機時改用 `sudo fdesetup authrestart`，可以跳過下一次解鎖。
- 蓋上筆電就會睡，要外接螢幕或保持開蓋。

## 安全注意

- SSH 只透過 Tailscale 內網連線，不對外開 port。
- 只用金鑰登入，關閉密碼登入（步驟 4）。
- 無人看管時不要用 `--permission-mode bypassPermissions`。
- 手機遺失時，到 Tailscale 後台移除該裝置，並從 `~/.ssh/authorized_keys` 刪掉它的公鑰。

## 檔案

- [`docs/setup-log.md`](docs/setup-log.md)：實際操作過程與踩雷紀錄
- [`scripts/`](scripts/)
  - `start-dev-session.sh`：建立或接回 tmux 的 `dev` session，並保持不睡
  - `start-remote-control.sh`：在 tmux 裡啟動 `claude remote-control`，並用 caffeinate 保持不睡
  - `autostart.sh` / `install-autostart.sh`：登入後自動重建 session（LaunchAgent）
- [`config/`](config/)：自動啟動清單、sshd 設定
