import QtQuick
import QtQuick.Shapes
import "../theme"

// Huge outlined workspace numeral (stroke only), bottom right of the screen.
Shape {
  id: root
  property int number: 1
  property real size: 820
  preferredRendererType: Shape.CurveRenderer
  ShapePath {
    strokeColor: Theme.inkFaint
    strokeWidth: 1.5
    fillColor: "transparent"
    PathText {
      text: String(root.number).padStart(2, "0")
      font.family: Theme.sans
      font.weight: Font.Medium
      font.pixelSize: root.size
      font.letterSpacing: -root.size * 0.04
    }
  }
}
