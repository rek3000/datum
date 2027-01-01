import QtQuick
import QtQuick.Shapes
import "../theme"
import "../primitives"

// Line drawing of the path out: this computer, the link (Ethernet or Wi-Fi
// router), the internet. Live links are drawn in the link color with packet
// ticks moving down (left) and up (right); speed follows the traffic.
// A missing hop is hatched and muted.
Item {
  id: root
  property string via: ""            // "ethernet" | "wifi" | ""
  property string viaName: ""        // connection name or SSID
  property bool online: via !== ""
  property real down: 0              // bytes per second
  property real up: 0
  property int signal: 0             // Wi-Fi 0..100
  property bool live: true           // animate only while shown
  implicitHeight: 68

  readonly property int node: 40
  readonly property real gap: (width - node * 3) / 2
  readonly property real midY: node / 2
  readonly property color lineCol: online ? Theme.link : Theme.inkMuted

  component Node: Item {
    width: root.node; height: root.node
    property string caption
    property bool dim: false
    property bool caps: true
    property int side: 0             // -1 or 1: the caption lines up with that edge
    Label {
      anchors.top: parent.bottom; anchors.topMargin: 8
      x: parent.side < 0 ? 0 : parent.side > 0 ? parent.width - width : (parent.width - width) / 2
      width: Math.min(implicitWidth, root.gap + root.node - 8); elide: Text.ElideRight
      horizontalAlignment: Text.AlignHCenter
      text: parent.caption; caps: parent.caps; size: Theme.sizeCaption; tone: parent.dim ? "muted" : "ink"
      Tip { text: parent.truncated ? parent.text : "" }
    }
  }

  // This computer: a laptop.
  Node {
    id: pc; caption: "This PC"; side: -1
    Shape {
      anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
      ShapePath {
        strokeColor: Theme.ink; strokeWidth: 1; fillColor: "transparent"
        startX: 7; startY: 6
        PathLine { x: 33; y: 6 } PathLine { x: 33; y: 26 } PathLine { x: 7; y: 26 } PathLine { x: 7; y: 6 }
        PathMove { x: 7; y: 26 } PathLine { x: 1; y: 33 } PathLine { x: 39; y: 33 } PathLine { x: 33; y: 26 }
      }
    }
  }
  // The hop: a router with antennas for Wi-Fi, a wall jack for Ethernet.
  Node {
    id: hop; x: root.node + root.gap
    caption: root.online ? (root.viaName || (root.via === "wifi" ? "Wi-Fi" : "Ethernet")) : "No link"
    dim: !root.online; caps: !root.online || root.viaName === ""
    Shape {
      anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
      ShapePath {
        strokeColor: root.online ? Theme.ink : Theme.inkMuted; strokeWidth: 1; fillColor: "transparent"
        startX: 4; startY: 22
        PathLine { x: 36; y: 22 } PathLine { x: 36; y: 34 } PathLine { x: 4; y: 34 } PathLine { x: 4; y: 22 }
        PathMove { x: 10; y: 22 } PathLine { x: root.via === "ethernet" ? 10 : 8; y: root.via === "ethernet" ? 22 : 6 }
        PathMove { x: 30; y: 22 } PathLine { x: root.via === "ethernet" ? 30 : 32; y: root.via === "ethernet" ? 22 : 6 }
      }
    }
    // status lamps on the router face
    Row {
      x: 9; y: 26; spacing: 4
      Repeater {
        model: 4
        Rectangle {
          required property int index
          width: 3; height: 3
          color: root.online && (root.via !== "wifi" || index < Math.ceil(root.signal / 25)) ? Theme.link : Theme.inkFaint
        }
      }
    }
    Hatch { visible: !root.online; x: 5; y: 23; width: 30; height: 10 }
  }
  // The internet: a globe.
  Node {
    id: net; x: (root.node + root.gap) * 2
    caption: "Internet"; side: 1; dim: !root.online
    Shape {
      anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
      ShapePath {
        strokeColor: root.online ? Theme.ink : Theme.inkMuted; strokeWidth: 1; fillColor: "transparent"
        PathAngleArc { centerX: 20; centerY: 20; radiusX: 17; radiusY: 17; startAngle: 0; sweepAngle: 360 }
        PathMove { x: 20; y: 3 }
        PathAngleArc { centerX: 20; centerY: 20; radiusX: 7; radiusY: 17; startAngle: -90; sweepAngle: 360 }
        PathMove { x: 3; y: 20 } PathLine { x: 37; y: 20 }
        PathMove { x: 6; y: 11 } PathLine { x: 34; y: 11 }
        PathMove { x: 6; y: 29 } PathLine { x: 34; y: 29 }
      }
    }
  }

  // Links with packet ticks. Down packets run right to left on the upper
  // track, up packets left to right on the lower one.
  component Link: Item {
    id: link
    property real rate: 0
    property bool upper: true
    property bool on: root.online
    height: 1
    Rule { width: parent.width; color: root.lineCol; opacity: link.on ? 1 : 0.5 }
    property real phase: 0
    NumberAnimation on phase {
      running: root.live && link.on && link.rate > 512 && !Theme.still; loops: Animation.Infinite
      from: 0; to: 1
      // 1 KB/s crawls, 10 MB/s rushes.
      duration: Math.max(300, 2400 - 500 * Math.log10(Math.max(1, link.rate / 1024)))
    }
    Repeater {
      model: link.on && link.rate > 512 ? 3 : 0
      Rectangle {
        required property int index
        readonly property real t: (link.phase + index / 3) % 1
        width: 4; height: 3; y: link.upper ? -4 : 2
        x: (link.upper ? 1 - t : t) * (link.width - 4)
        color: Theme.link
      }
    }
  }
  Link { x: root.node + 4; y: root.midY; width: root.gap - 8; rate: Math.max(root.down, root.up); upper: root.down >= root.up }
  Link { x: root.node * 2 + root.gap + 4; y: root.midY; width: root.gap - 8; rate: Math.max(root.down, root.up); upper: root.down >= root.up }
}
