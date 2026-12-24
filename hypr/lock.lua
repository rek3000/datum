-- Lock screen safety. If the DATUM shell crashes while locked, Hyprland keeps
-- the session locked and shows its "locker died" screen. This lets the
-- restarted shell take the lock over again.
hl.config({ misc = { allow_session_lock_restore = true } })
