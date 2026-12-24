pragma ComponentBehavior: Bound

import QtQuick

Rectangle {
  id: root

  required property var bar
  required property var paletteTokens
  property var layoutSession: null
  property string screenName: ""

  color: paletteTokens.plate

  // Edge profile of the prototype's 14px blur, offset two pixels inward.
  Rectangle {
    id: shadow
    readonly property color tint: root.paletteTokens.shade
    function fade(a) { return Qt.rgba(tint.r, tint.g, tint.b, tint.a * a) }
    readonly property bool onRight: root.bar.position === "right"
    x: onRight ? -width : root.width
    width: 22
    height: root.height
    rotation: onRight ? 180 : 0
    gradient: Gradient {
      orientation: Gradient.Horizontal
      GradientStop { position: 0; color: shadow.fade(0.61) }
      GradientStop { position: 0.3; color: shadow.fade(0.26) }
      GradientStop { position: 0.6; color: shadow.fade(0.055) }
      GradientStop { position: 1; color: shadow.fade(0) }
    }
  }
}
