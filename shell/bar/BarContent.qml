import QtQuick
import "../theme"
import "../primitives"
import "../services"

// Ruled full-width bar: mark and workspaces | window title | status and clock.
Rectangle {
  id: root
  property bool showTray: false
  implicitHeight: Theme.barHeight
  color: Theme.paper

  component Sep: Rectangle { width: 1; height: 14; color: Theme.inkFaint; anchors.verticalCenter: parent?.verticalCenter }
  component Readout: Row {
    property string key; property string value
    spacing: 6
    Label { text: key; tone: "muted" }
    Label { text: value }
  }

  Row {
    anchors { left: parent.left; leftMargin: Theme.gapM; verticalCenter: parent.verticalCenter }
    spacing: 14
    Mark { anchors.verticalCenter: parent.verticalCenter }
    Label { text: "DATUM"; strong: true; anchors.verticalCenter: parent.verticalCenter }
    Sep {}
    Workspaces { anchors.verticalCenter: parent.verticalCenter }
  }

  Row {
    anchors.centerIn: parent
    spacing: 10
    visible: Compositor.activeTitle !== ""
    Label { text: "WIN"; tone: "muted"; anchors.baseline: title.baseline }
    Text {
      id: title
      text: Compositor.activeTitle
      width: Math.min(implicitWidth, root.width * 0.36)
      elide: Text.ElideMiddle
      color: Theme.ink
      font.family: Theme.sans
      font.pixelSize: 12
      renderType: Text.NativeRendering
    }
  }

  Row {
    anchors { right: parent.right; rightMargin: Theme.gapM; verticalCenter: parent.verticalCenter }
    spacing: 14
    Tray { visible: root.showTray; anchors.verticalCenter: parent.verticalCenter }
    Sep { visible: root.showTray }
    Readout { visible: Power.present; key: Power.charging ? "CHG" : "BAT"; value: Power.percent; anchors.verticalCenter: parent.verticalCenter }
    Sep { visible: Power.present }
    Readout { key: Time.day; value: Time.date; anchors.verticalCenter: parent.verticalCenter }
    Label { text: Time.time; strong: true; anchors.verticalCenter: parent.verticalCenter }
  }

  Rule { anchors.bottom: parent.bottom; width: parent.width }
}
