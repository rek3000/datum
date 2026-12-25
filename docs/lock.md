# Lock screen

How the DATUM lock screen works, and how it works with logind.

## Parts

| Part | File | Job |
|---|---|---|
| Lock | `shell/lock/Lock.qml` | Holds the `ext-session-lock` (WlSessionLock), one surface per screen, IPC target `lock` |
| LockContext | `shell/lock/LockContext.qml` | Lock state, PAM (`login` service), crash flag, logind `LockedHint` |
| LockPoster | `shell/lock/LockPoster.qml` | The poster layout: host, user, date, uptime, battery, time, password blocks |
| Idle | `shell/idle/Idle.qml` | Idle timers, sleep inhibitor, logind signal watcher |
| Hyprland | `hypr/lock.lua`, `hypr/binds.lua` | `allow_session_lock_restore`, Super+L |

## Flow

```mermaid
sequenceDiagram
  participant T as Trigger
  participant C as LockContext
  participant H as Hyprland
  participant P as PAM
  participant L as logind
  T->>C: Super+L, idle 5:00, loginctl lock-session, PrepareForSleep
  C->>C: write $XDG_RUNTIME_DIR/datum-locked = 1
  C->>H: ext-session-lock: lock, one surface per screen
  C->>L: SetLockedHint(true)
  Note over H: all input goes to the lock surfaces only
  T->>C: password + Enter
  C->>P: pam_start("login"), answer the prompt
  P-->>C: Success or Failed
  C->>H: unlock (on Success)
  C->>L: SetLockedHint(false)
  C->>C: flag = 0
```

## Triggers

| Trigger | How it reaches the shell |
|---|---|
| Super+L | `qs -c datum ipc call lock lock` |
| Idle 5:00 | `IdleMonitor` (respects idle inhibitors) |
| `loginctl lock-session` | logind `Session.Lock` signal on this session's object path |
| `loginctl unlock-session` | logind `Session.Unlock` signal. It unlocks without a password, because logind has already authorized the caller through polkit |
| Suspend (lid, idle, menu) | logind `PrepareForSleep(true)`. A delay inhibitor holds the suspend until the lock surface is up |

The shell obeys signals for its own session only (`GetSessionByPID`). A lock on
another seat or session does not affect this one.

## Safety

- **The shell crashes while locked.** `ext-session-lock` keeps the screen
  locked, and Hyprland shows its "locker died" screen. The loop in
  `hypr/run-shell.sh` restarts the shell. The shell reads the flag file and
  locks again (`misc.allow_session_lock_restore`).
- **The lock is stuck.** Open a text console (Ctrl+Alt+F3). Find the session id
  with `loginctl list-sessions`. Then run `loginctl unlock-session <id>`.
- **Wrong passwords.** PAM `login` runs `pam_faillock`. The limit is `deny` in
  `/etc/security/faillock.conf`. After that many failures, PAM locks the account
  for a time. `deny = 0` turns the limit off.
- **Work behind the lock.** The desktop tiles stop their polls and animations
  while the screen is locked.
