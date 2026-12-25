import QtQuick
import QtQuick.Effects

Item {
  id: root

  required property var bar
  readonly property string resolvedText: {
    const target = bar ? bar.tooltipTarget : null
    return target && target.tooltipText !== undefined
      ? String(target.tooltipText) : String(bar ? bar.tooltipText || "" : "")
  }

  readonly property int cutSign: bar?.tooltipTarget?.cutSign ?? 0
  implicitWidth: tooltipBubble.implicitWidth
  implicitHeight: tooltipBubble.implicitHeight

  Loader {
    anchors.fill: tooltipBubble
    active: !root.cutSign && root.bar.visualTokens.shellStyle === "shibumi"
      && root.bar.visualTokens.shadowEnabled === true
    z: -1
    sourceComponent: RectangularShadow {
      radius: tooltipBubble.radius
      blur: 8
      offset: Qt.vector2d(0, root.bar.position === "bottom" ? -1 : 1)
      color: root.bar.visualTokens.pillShadow ?? Qt.rgba(0, 0, 0, 0.55)
    }
  }

  Rectangle {
    id: tooltipBubble

    anchors.fill: parent
    implicitWidth: root.cutSign ? 20 : tooltipLabel.implicitWidth
      + 2 * root.bar.visualTokens.tooltipPaddingX
    implicitHeight: root.cutSign ? 20 : tooltipLabel.implicitHeight
      + 2 * root.bar.visualTokens.tooltipPaddingY
    color: root.cutSign ? root.bar.visualTokens.stateService?.selectedColor ?? root.bar.urgent : root.bar.background
    border.color: root.bar.visualTokens.pillBorder
    border.width: root.cutSign ? 0 : root.bar.visualTokens.panelBorderWidth
    radius: root.cutSign ? 10 : root.bar.visualTokens.tooltipRadius

    Text {
      id: tooltipLabel

      anchors.centerIn: parent
      text: root.cutSign ? String.fromCodePoint(root.cutSign) : root.resolvedText
      color: root.cutSign ? root.bar.background : root.bar.foreground
      font.family: root.bar.fontFamily
      font.pixelSize: 12
      font.letterSpacing: root.cutSign ? 0 : 1
      renderType: Text.NativeRendering
    }
  }
}
