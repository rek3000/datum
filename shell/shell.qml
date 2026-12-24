//@ pragma UseQApplication
import QtQuick
import Quickshell
import "theme"

// Smoke test until M1: prints tokens for both modes, then exits.
ShellRoot {
  Component.onCompleted: {
    console.log("datum: light paper=" + Theme.paper + " ink=" + Theme.ink + " signal=" + Theme.signal);
    Theme.themeName = "dark";
    Qt.callLater(() => {
      console.log("datum: dark paper=" + Theme.paper + " ink=" + Theme.ink + " signal=" + Theme.signal);
      Qt.quit();
    });
  }
}
