pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Commons as Commons

Item {
  id: card
  required property var host
  required property int inset
  function duration(ms) { return Commons.Style.duration?.(ms) ?? ms }
  // Direct opens also spend a frame mapping the input surface and settling
  // the loaded content. A tag or a previous card is already on screen.
  property bool direct: false
  readonly property int growth: duration(direct ? 230 : 260)
  readonly property alias clipItem: crop
  property rect bounds
  opacity: 0
  visible: opacity > 0
  x: host.onRight ? (host.screen?.width ?? 0) - inset - width : inset
  y: bounds.y
  width: bounds.width
  height: bounds.height
  Behavior on bounds {
    enabled: card.opacity > 0
    PropertyAnimation {
      duration: card.growth
      easing.type: Easing.BezierSpline
      easing.bezierCurve: [0.37,0.02, 0.46,0.85, 0.80,0.99, 0.86,1.02, 0.94,1.005, 1,1]
    }
  }
  Behavior on opacity { NumberAnimation { duration: card.duration(140); easing.type: Easing.OutCubic } }
  // Scissor the blur to four non-overlapping strips. The opaque plate
  // covers the rest, including on the largest (settings) surface.
  Repeater {
    model: 4
    delegate: Item {
      required property int index
      clip: true
      x: index === 1 ? card.width - 5 : -24
      y: index === 3 ? card.height - 5 : index === 2 ? -24 : 5
      width: index < 2 ? 29 : card.width + 48
      height: index < 2 ? Math.max(0, card.height - 10) : 29
      RectangularShadow {
        x: -parent.x; y: -parent.y; width: card.width; height: card.height
        radius: fill.radius; offset: Qt.vector2d(0, 2)
        blur: 10; color: card.host.tokens.shade
      }
    }
  }
  Rectangle {
    id: fill
    anchors.fill: parent
    radius: 8
    color: card.host.tokens.plate
  }
  Item {
    id: crop
    anchors.fill: parent
    clip: true
  }
}
