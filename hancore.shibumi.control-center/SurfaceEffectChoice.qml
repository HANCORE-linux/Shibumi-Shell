pragma ComponentBehavior: Bound

import QtQuick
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

  readonly property bool compact: height < Commons.Style.space(52)
  activeFocusOnTab: true
  Accessible.role: Accessible.RadioButton
  Accessible.checkable: true
  Accessible.onPressAction: clicked()
  Accessible.name: label
  Accessible.description: detail
  Accessible.checked: selected
  radius: controller.controlRadius
  color: pointer.containsMouse
    ? controller.buttonHoverFillColor : controller.buttonFillColor
  readonly property bool focusRing: activeFocus && controller.mouseFocus !== root
  border.width: focusRing ? 2 : selected ? Math.max(1, controller.controlBorderWidth) : controller.controlBorderWidth
  border.color: focusRing ? foreground : selected ? accent
    : pointer.containsMouse ? controller.buttonHoverBorderColor
    : controller.controlBorderColor

  Behavior on color { ColorAnimation { duration: 100 } }

  Item {
    id: preview

    anchors.top: parent.top
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.topMargin: root.compact ? 0 : Commons.Style.space(4)
    width: Math.min(parent.width - Commons.Style.space(12),
      Commons.Style.space(52))
    height: Commons.Style.space(root.compact ? 14 : 28)
    scale: root.compact ? .6 : 1

    Gradient {
      id: glassGradient
      orientation: Gradient.Horizontal
      GradientStop { position: 0; color: Commons.Util.alpha(root.accent, 0.75) }
      GradientStop { position: 0.55; color: Commons.Util.alpha(root.accent, 0.25) }
      GradientStop { position: 1; color: Commons.Util.alpha(root.foreground, 0.4) }
    }

    Row {
      anchors.centerIn: parent
      spacing: Commons.Style.space(3)
      Repeater {
        model: root.effectKey === "clear" ? [9, 3, 3, 3] : []
        Rectangle {
          required property int modelData
          width: Commons.Style.space(modelData); height: Commons.Style.space(3); radius: height / 2
          color: root.selected ? root.accent : Commons.Util.alpha(root.foreground, .75)
        }
      }
    }

    Rectangle {
      visible: root.effectKey !== "clear"
      anchors.centerIn: parent
      width: Math.min(parent.width, Commons.Style.space(44))
      height: Commons.Style.space(15)
      radius: height / 2
      gradient: root.effectKey === "glass" ? glassGradient : null
      color: Commons.Util.alpha(root.foreground, 0.42)
      border.width: root.effectKey === "glass" ? 1 : 0
      border.color: root.selected
        ? root.accent : Commons.Util.alpha(root.foreground, 0.64)
    }
  }

  Text {
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: parent.bottom
    anchors.bottomMargin: Commons.Style.space(root.compact ? 2 : 4)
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
    onClicked: { root.controller.focusByMouse(root); root.clicked() }
  }

  Keys.onReturnPressed: root.clicked()
  Keys.onEnterPressed: root.clicked()
  Keys.onSpacePressed: root.clicked()
}
