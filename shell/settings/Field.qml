import QtQuick
import "../theme"
import "../primitives"

// One-line text box. `accepted(text)` on Enter or when focus leaves with a
// changed value. `valid` turns the outline red while the text is wrong.
Rectangle {
  id: root
  property string text: ""
  property string placeholder: ""
  property bool mono: false
  property bool valid: true
  property int fieldWidth: 160
  signal accepted(string text)
  readonly property string shown: input.text
  implicitWidth: fieldWidth
  implicitHeight: Theme.controlM
  color: "transparent"
  radius: Theme.radiusCell
  border.width: input.activeFocus || !valid ? Theme.focusRing : Theme.hairline
  border.color: input.activeFocus || !valid ? Theme.signal : Theme.ink
  onTextChanged: if (!input.activeFocus) input.text = text
  function kbActivate() { input.forceActiveFocus(); }

  TextInput {
    id: input
    x: 10; width: parent.width - 20; anchors.verticalCenter: parent.verticalCenter
    text: root.text
    clip: true
    font.family: root.mono ? Theme.mono : Theme.sans; font.pixelSize: Theme.sizeBody
    color: Theme.ink; selectionColor: Theme.ink; selectedTextColor: Theme.paper
    onAccepted: { root.accepted(text); focus = false; }
    onActiveFocusChanged: if (!activeFocus && text !== root.text) root.accepted(text)
    Keys.onEscapePressed: (e) => { text = root.text; focus = false; e.accepted = true; }
    Text {
      visible: !input.text && !input.activeFocus
      text: root.placeholder
      font: input.font; color: Theme.inkMuted
      anchors.verticalCenter: parent.verticalCenter
    }
  }
}
