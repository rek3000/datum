import QtQuick
import "../theme"

// Mono caps label. tone: "ink" | "muted" | "faint" | "signal" | "onSignal" | "paper".
Text {
  property string tone: "ink"
  property bool caps: true
  property bool strong: false
  property int size: Theme.sizeLabel
  font.family: Theme.mono
  font.pixelSize: size
  font.weight: strong ? Font.Medium : Font.Normal
  font.capitalization: caps ? Font.AllUppercase : Font.MixedCase
  font.letterSpacing: caps ? size * Theme.tracking : 0
  color: ({ ink: Theme.ink, muted: Theme.inkMuted, faint: Theme.inkFaint, signal: Theme.signal,
            onSignal: Theme.onSignal, paper: Theme.paper })[tone] ?? Theme.ink
  renderType: Text.NativeRendering
  verticalAlignment: Text.AlignVCenter
}
