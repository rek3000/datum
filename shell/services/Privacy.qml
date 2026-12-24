pragma Singleton
import QtQuick
import Quickshell

// Private browsing stays off DATUM surfaces: window titles, now playing.
Singleton {
  // Window title suffixes of private windows (Firefox, Zen, LibreWolf:
  // "Private Browsing"; Chromium family: "Incognito"; Brave: "Private").
  readonly property var titlePattern: /Private Browsing|Incognito|\(Private\)/i
  function isPrivateTitle(t) { return titlePattern.test(t ?? ""); }
}
