import QtQuick
import "../theme"

// A short line of text. tone: "ink" | "muted" | "signal" | "signalInk" | "paper".
Text {
  property string tone: "ink"
  property bool strong: false
  property int size: Theme.sizeLabel
  font.family: Theme.sans
  font.pixelSize: size
  font.weight: strong ? Font.DemiBold : Font.Normal
  font.features: { "tnum": 1 }          // numbers do not jump when they change
  color: ({ ink: Theme.ink, muted: Theme.inkMuted, signal: Theme.signalText,
            signalInk: Theme.signalInk, paper: Theme.paper })[tone] ?? Theme.ink
  renderType: Text.NativeRendering
  style: Theme.textStyle; styleColor: "transparent"   // whole glyph tops, see Theme
  verticalAlignment: Text.AlignVCenter
}
