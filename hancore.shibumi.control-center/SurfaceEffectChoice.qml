pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Commons as Commons

Rectangle {
  id: root

  required property var controller
  required property string effectKey
  required property string label
  required property string detail
  property bool selected: false
  property color foreground: Commons.Color.menu.text
  property color accent: Commons.Color.menu.selectedText
  property real uiScale: 1
  signal clicked()

  height: Commons.Style.space(52)
  activeFocusOnTab: true
  Accessible.role: effectKey === "glass" || effectKey === "opaque"
    ? Accessible.RadioButton : Accessible.CheckBox
  Accessible.name: label
  Accessible.description: detail
  Accessible.checked: selected
  radius: controller.controlRadius
  color: pointer.containsMouse
    ? controller.buttonHoverFillColor : controller.buttonFillColor
  border.width: selected || activeFocus
    ? Math.max(1, controller.controlBorderWidth)
    : controller.controlBorderWidth
  border.color: selected ? accent : activeFocus ? foreground
    : pointer.containsMouse ? controller.buttonHoverBorderColor
    : controller.controlBorderColor

  Behavior on color { ColorAnimation { duration: 100 } }

  Item {
    id: preview

    anchors.top: parent.top
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.topMargin: Commons.Style.space(4)
    width: Math.min(parent.width - Commons.Style.space(12),
      Commons.Style.space(52))
    height: Commons.Style.space(28)

    Gradient {
      id: glassGradient
      orientation: Gradient.Horizontal
      GradientStop { position: 0; color: Commons.Util.alpha(root.accent, 0.75) }
      GradientStop { position: 0.55; color: Commons.Util.alpha(root.accent, 0.25) }
      GradientStop { position: 1; color: Commons.Util.alpha(root.foreground, 0.4) }
    }

    Loader {
      anchors.fill: sample
      active: root.effectKey === "shadow"
      sourceComponent: RectangularShadow {
        radius: sample.radius
        blur: 6
        offset: Qt.vector2d(0, 2)
        color: Qt.rgba(0, 0, 0, 0.72)
      }
    }

    Rectangle {
      id: sample

      anchors.centerIn: parent
      readonly property bool card: root.effectKey === "panelBorder"
      width: Math.min(parent.width, Commons.Style.space(card ? 26 : 44))
      height: Commons.Style.space(card ? 21 : 15)
      radius: card ? Commons.Style.space(4) : height / 2
      gradient: root.effectKey === "glass" ? glassGradient : null
      color: Commons.Util.alpha(root.foreground, root.effectKey === "opaque" ? 0.42 : 0.11)
      border.width: card || root.effectKey === "border" || root.effectKey === "glass" ? 1 : 0
      border.color: root.selected
        ? root.accent : Commons.Util.alpha(root.foreground, 0.64)
    }
  }

  Text {
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: parent.bottom
    anchors.bottomMargin: Commons.Style.space(4)
    text: root.label
    color: root.selected ? root.accent : root.foreground
    font.family: root.controller.marketFont
    font.pixelSize: Commons.Style.font.caption * root.uiScale
    font.weight: root.selected ? Font.DemiBold : Font.Normal
    font.letterSpacing: 0.25
    renderType: Text.NativeRendering
  }

  Rectangle {
    anchors.top: parent.top
    anchors.right: parent.right
    anchors.margins: Commons.Style.space(5)
    width: Commons.Style.space(4)
    height: width
    radius: width / 2
    visible: root.selected
    color: root.accent
  }

  MouseArea {
    id: pointer

    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }

  Keys.onReturnPressed: root.clicked()
  Keys.onEnterPressed: root.clicked()
  Keys.onSpacePressed: root.clicked()
}
