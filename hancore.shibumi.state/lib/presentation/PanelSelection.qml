pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import qs.Commons as Commons

Rectangle {
  id: choice
  required property var panel
  required property string first
  required property string second
  required property bool secondSelected
  property alias firstEnabled: leftButton.enabled
  property alias secondEnabled: rightButton.enabled
  signal selected(bool second)

  implicitHeight: Commons.Style.space(20)
  implicitWidth: options.width + 2 * border.width
  color: "transparent"
  radius: panel.controlRadius
  border.width: panel.controlBorderWidth
  border.color: panel.controlBorderColor
  Row {
    id: options
    anchors.centerIn: parent
    Segment { id: leftButton; text: choice.first; current: !choice.secondSelected }
    Segment { id: rightButton; text: choice.second; current: choice.secondSelected }
  }
  component Segment: Controls.AbstractButton {
    id: segment
    required property bool current
    height: choice.height - choice.border.width * 2
    horizontalPadding: Commons.Style.space(8)
    hoverEnabled: true
    opacity: enabled ? 1 : 0.42
    Accessible.role: Accessible.RadioButton
    Accessible.checked: current
    onClicked: choice.selected(segment === rightButton)
    Keys.onReturnPressed: click()
    Keys.onEnterPressed: click()
    HoverHandler { cursorShape: Qt.PointingHandCursor }
    background: Rectangle {
      radius: Math.max(0, choice.radius - choice.border.width)
      topRightRadius: segment === leftButton ? 0 : radius
      bottomRightRadius: topRightRadius
      topLeftRadius: segment === rightButton ? 0 : radius
      bottomLeftRadius: topLeftRadius
      color: segment.current ? choice.panel.controlActiveFillColor
        : segment.hovered ? choice.panel.controlHoverFillColor : "transparent"
    }
    contentItem: Text {
      text: segment.text
      textFormat: Text.PlainText
      color: segment.activeFocus ? choice.panel.controlAccent
        : segment.current ? choice.panel.controlForeground : choice.panel.controlMutedHigh
      font.family: choice.panel.bar ? choice.panel.bar.fontFamily : Commons.Style.font.family
      font.pixelSize: Commons.Style.font.caption
      verticalAlignment: Text.AlignVCenter
      renderType: Text.NativeRendering
    }
  }
}
