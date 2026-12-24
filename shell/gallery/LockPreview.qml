import QtQuick
import "../lock"

// Lock poster with a stand-in context, for snapshots. No PAM, no session lock.
LockPoster {
  width: 1920; height: 1080
  ctx: QtObject {
    property string password: "datum-pw7"
    property string status: "Wrong password"
    property bool failed: true
    property bool busy: false
  }
}
