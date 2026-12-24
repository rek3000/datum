# Lock screen

How the DATUM lock screen works, and how it fits with logind.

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
| `loginctl unlock-session` | logind `Session.Unlock` signal. Unlocks without a password; logind has already authorized the caller through polkit |
| Suspend (lid, idle, menu) | logind `PrepareForSleep(true)`. A delay inhibitor holds the suspend until the lock surface is up |

Only signals for the shell's own session (`GetSessionByPID`) are honored, so
locking another seat or session does not affect this one.

## Safety

- **Shell crash while locked.** `ext-session-lock` keeps the screen locked when
  the locker dies. Hyprland shows its "locker died" screen. The respawn loop in
  `hypr/autostart.lua` restarts the shell, it reads the flag file, and locks
  again (`misc.allow_session_lock_restore`).
- **Stuck lock.** From a text console (Ctrl+Alt+F3) run
  `loginctl unlock-session <id>` (find the id with `loginctl list-sessions`).
- **Failed attempts.** PAM `login` runs `pam_faillock`. On this machine
  `deny = 0` in `/etc/security/faillock.conf`, so failures never lock the account.
