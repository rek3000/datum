pragma Singleton
import QtQuick
import Quickshell

// Optional UI sounds, off by default (Settings > Sound > Interface sounds).
// Three only: tick (a value set from the keyboard, a mode change), confirm
// (an action that needed a second Enter ran), error (something failed, or a
// critical notification). Never while do not disturb is on.
Singleton {
  readonly property bool on: Settings.value("sound.ui") && !Notifs.quiet
  property real last: 0
  function play(name) {
    if (!on || Date.now() - last < 60) return;    // never stack
    last = Date.now();
    Quickshell.execDetached(["pw-play", "--volume", "0.6", "--media-role", "Notification", Quickshell.shellPath("sounds/" + name + ".wav")]);
  }
  // Settings preview: plays even when off.
  function preview(name) { Quickshell.execDetached(["pw-play", "--volume", "0.6", Quickshell.shellPath("sounds/" + name + ".wav")]); }
}
