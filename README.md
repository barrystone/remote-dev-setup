# remote-dev-setup

English | [繁體中文](README.zh-TW.md)

Keep a Mac awake with sessions that survive disconnects, and drive Claude Code on it from your phone.

> **Platform**: this is a working example on an **Intel Mac** (macOS). On Apple Silicon the steps are the same, except Homebrew lives in `/opt/homebrew` and tmux installs from a prebuilt bottle in seconds. On Windows the idea carries over but the tools differ. See [On Windows](#on-windows).

## Architecture

```
Phone (Termius/Blink or the Claude app)
   │  Tailscale private network (WireGuard-encrypted, no open ports)
   ▼
Mac: SSH → tmux session ; claude remote-control ; caffeinate / pmset keep it awake
```

Two paths, side by side:

| Path | How you connect | Best for |
|---|---|---|
| Remote Control | Pick the session in the Claude app or claude.ai/code | Day-to-day prompts, checking progress, approving permissions |
| SSH + tmux | SSH app on the phone, over Tailscale | Claude is stuck, running git/brew, reading logs, restarting services |

## Pros and cons of this approach

### Pros

- **Your own dev environment**: local files, git config, credentials, installed tools and local databases all just work. Nothing to rebuild in the cloud.
- **Survives disconnects**: work runs inside tmux, so dropping the connection, switching apps or changing networks doesn't stop it. Reconnect and pick up where you left off.
- **Small attack surface**: SSH is only reachable inside the Tailscale network. No router port forwarding, invisible to internet scans.
- **Nearly free**: uses a Mac you already have. Tailscale's personal plan is free, and there's no cloud VM to rent.
- **Phone-friendly**: Remote Control is a chat interface, far easier than typing shell commands on a phone.
- **Keeps working while you're away**: hand long tasks (builds, tests, refactors) to Claude, then check progress and approve next steps from your phone.

### Cons

- **The Mac must stay on**: plugged in, lid open (`pmset sleep 0` can't stop lid-close sleep). It uses power, and keeping the battery at 100% wears it faster.
- **A reboot needs someone at the Mac**: with FileVault on, someone has to unlock the Mac after a restart before Tailscale and SSH come up. A macOS auto-update or a power cut can lock you out for the day.
- **Single machine**: if the Mac crashes, goes offline or loses power, remote access is gone. There's no fallback.
- **macOS privacy limits (TCC)**: processes started over SSH can't read `~/Documents` or `~/Desktop` and have no screen-recording permission, so projects have to live somewhere like `~/projects`.
- **Your phone is the key**: it holds the SSH key and a logged-in Claude session. Losing the phone is like losing the key to your Mac. Lock it, and revoke the device in Tailscale if needed.
- **Claude runs as you**: unattended, it can touch every file and credential you own. Don't use `bypassPermissions`.
- **SSH on a phone is painful**: small screen, soft keyboard. Good for emergencies, not for long sessions.
- **Needs internet**: Remote Control talks to Anthropic's service, so both the Mac and the phone need a connection.

### Compared with alternatives

| Approach | Pros | Cons |
|---|---|---|
| **This repo (Tailscale + SSH/tmux + Remote Control)** | Local environment, free, small attack surface | Mac must stay on; a reboot needs a manual unlock |
| Claude Code on the web (claude.ai/code) | No machine of your own, always available | No access to local files, local services or credentials |
| Remote desktop (VNC, Chrome Remote Desktop) | Full GUI | Laggy on a phone, data-heavy, awkward to use |
| Port-forward SSH to the internet | No Tailscale needed | Exposed to brute-force scans; not recommended |
| Cloud VM / Codespaces | Always on, immune to local power cuts | Costs money, rebuild your environment, data lives in the cloud |

## Setup from scratch

Some commands need `sudo`, so type the password on the Mac yourself. For the actual run-through, see [`docs/setup-log.md`](docs/setup-log.md) (Chinese).

### 1. Don't sleep on AC power

```sh
sudo pmset -c sleep 0          # -c = AC power only; battery still sleeps normally
pmset -g custom                # check AC Power shows sleep 0
```

Also turn on "Wake for network access" in System Settings → Battery → Options. Keep the laptop lid open, or use an external display.

### 2. Install tmux

```sh
brew install tmux
```

Intel Macs have no prebuilt bottle, so it builds from source. That can take 5+ minutes.

### 3. Tailscale (Mac and phone)

```sh
brew install --cask tailscale  # needs sudo
```

Open the Tailscale app and sign in. Install Tailscale on the phone too and sign in to the same account. Check:

```sh
tailscale status               # shows both the Mac and the phone; the Mac gets a 100.x.x.x IP
```

(`tailscale status` hangs before you sign in. That's expected.)

### 4. Turn on SSH, key-only

1. Turn on "Remote Login" in System Settings → General → Sharing. (`systemsetup -setremotelogin on` may silently fail without Full Disk Access.)
2. Check: `nc -z localhost 22`
3. Generate an ed25519 key in the phone's SSH app (Termius / Blink) and add the public key to `~/.ssh/authorized_keys` on the Mac.
4. Once key login works from the phone, turn off password login:
   ```sh
   sudo cp config/sshd-nopassword.conf /etc/ssh/sshd_config.d/200-nopassword.conf
   ```
   **Order matters**: confirm key login works before turning off passwords, or you'll lock yourself out.

### 5. Move projects out of `~/Documents`

`~/Documents` and `~/Desktop` are protected by macOS TCC, so over SSH you'll get `Operation not permitted`. Move projects to `~/projects`.
To keep Claude Code's conversation history, also rename the matching folders in `~/.claude/projects/` and update the paths in `~/.claude.json` (back them up first).
Those folder names start with `-`, so prefix them with `./` when using `cp` / `mv`.

### 6. Start sessions

```sh
./scripts/start-dev-session.sh                              # general-purpose tmux dev session
./scripts/start-remote-control.sh ~/projects/my-app          # Remote Control; session name = folder name
RC_SPAWN=worktree ./scripts/start-remote-control.sh ~/projects/my-app   # separate git worktree per phone session
```

Both scripts tie `caffeinate` to the process, so the Mac stays awake while they run.

### 7. Restore after login

1. List the projects that should get Remote Control in `config/autostart-projects.txt`.
2. Install the LaunchAgent:
   ```sh
   ./scripts/install-autostart.sh              # --uninstall to remove
   ```

After login it recreates the `dev` session and starts Remote Control for each listed project. Logs: `~/Library/Logs/remote-dev-autostart.log`.

### 8. Test from the phone

1. Turn on Tailscale on the phone → SSH to the Mac's Tailscale IP → `tmux attach -t dev`
2. In the Claude app or claude.ai/code, pick the Mac's session and send a test prompt

## On Windows

The scripts in this repo are macOS-only (`pmset`, `caffeinate`, launchd). The same setup on Windows looks like this:

| Piece | macOS (this repo) | Windows |
|---|---|---|
| Private network | Tailscale | Tailscale (same; runs as a service) |
| SSH server | Remote Login | OpenSSH Server (optional feature) |
| Persistent sessions | tmux | tmux inside WSL2 |
| Claude Code | native | inside WSL2 (keeps tmux and Claude in one place) |
| Stay awake | `pmset` + `caffeinate` | `powercfg`, or PowerToys Awake |
| Restore after login | LaunchAgent | Task Scheduler (trigger: At log on) |

Steps (PowerShell as Administrator):

1. **Don't sleep on AC power**:
   ```powershell
   powercfg /change standby-timeout-ac 0
   powercfg /change hibernate-timeout-ac 0
   ```
   Under Control Panel → Power Options → "Choose what closing the lid does", set "Plugged in" to "Do nothing". Unlike a Mac, a Windows laptop can keep running with the lid closed.
2. **Install Tailscale** from tailscale.com and sign in with the same account as the phone.
3. **Turn on SSH**:
   ```powershell
   Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0
   Set-Service -Name sshd -StartupType Automatic
   Start-Service sshd
   ```
   Gotcha: if your account is an administrator, the public key goes in `C:\ProgramData\ssh\administrators_authorized_keys`, not `~\.ssh\authorized_keys`. Once key login works, set `PasswordAuthentication no` in `C:\ProgramData\ssh\sshd_config` and run `Restart-Service sshd`.
4. **Install WSL2** with `wsl --install`, then inside Ubuntu install tmux (`sudo apt install tmux`) and Claude Code. Keep projects in the Linux filesystem (`~/projects`), not under `/mnt/c`, which is much slower.
5. **Connect from the phone**: SSH to the PC's Tailscale IP, then `wsl -e tmux new -A -s dev`.
6. **Restore after login**: create a Task Scheduler task triggered "At log on" that runs `wsl -e tmux new -d -s dev`.

Windows-specific trade-offs:

- **Better**: lid-closed operation works; with BitLocker on TPM (no startup PIN) a reboot comes back without anyone at the machine, and Tailscale and sshd start before login.
- **Worse**: Windows Update restarts on its own (set active hours or pause updates); you need to log in for WSL and tmux to start; two layers (Windows + WSL) means two sets of paths, networking and permissions.

## Daily use

```sh
tmux attach -t dev || ./scripts/start-dev-session.sh    # after SSHing in
tmux attach -t rc-<name>                                 # watch Remote Control output
```

Remote Control runs in the tmux session `rc-<name>`, so it keeps running when you disconnect.

## Limitations

- With FileVault on, someone has to unlock the Mac after a reboot before autostart runs. For a planned restart, use `sudo fdesetup authrestart` to skip the next unlock.
- Closing the lid puts the laptop to sleep. Keep it open or use an external display.

## Security

- SSH is only reachable over Tailscale. No ports are open to the internet.
- Key-only login, with password login turned off (step 4).
- Don't use `--permission-mode bypassPermissions` unattended.
- If you lose the phone, remove it in the Tailscale admin console and delete its key from `~/.ssh/authorized_keys`.

## Files

- [`docs/setup-log.md`](docs/setup-log.md): actual setup steps and gotchas (Chinese)
- [`scripts/`](scripts/)
  - `start-dev-session.sh`: create or reattach the tmux `dev` session and keep the Mac awake
  - `start-remote-control.sh`: start `claude remote-control` inside tmux, with caffeinate
  - `autostart.sh` / `install-autostart.sh`: recreate sessions after login (LaunchAgent)
- [`config/`](config/): autostart list, sshd config
