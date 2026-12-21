pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import qs.Commons as Commons

Rectangle {
  id: choice
  required property var panel
  property string first
  property string second
  property bool secondSelected
  property bool firstEnabled: true
  property bool secondEnabled: true
  property var labels: [first, second]
  property int currentIndex: secondSelected ? 1 : 0
  signal indexSelected(int index)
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
    Repeater {
      model: choice.labels.length
      Segment {
        text: choice.labels[index]
        enabled: index === 0 ? choice.firstEnabled : index !== 1 || choice.secondEnabled
      }
    }
  }
  component Segment: Controls.AbstractButton {
    id: segment
    required property int index
    readonly property bool current: index === choice.currentIndex
    readonly property bool highlighted: choice.labels.length > 2 && current
    height: choice.height - choice.border.width * 2
    horizontalPadding: Commons.Style.space(8)
    hoverEnabled: true
    opacity: enabled ? 1 : 0.42
    Accessible.role: Accessible.RadioButton
    Accessible.checked: current
    onClicked: {
      choice.indexSelected(index)
      if (choice.labels.length === 2) choice.selected(index === 1)
    }
    Keys.onReturnPressed: click()
    Keys.onEnterPressed: click()
    HoverHandler { cursorShape: Qt.PointingHandCursor }
    background: Rectangle {
      radius: Math.max(0, choice.radius - choice.border.width)
      topRightRadius: segment.index === choice.labels.length - 1 || segment.highlighted ? radius : 0
      bottomRightRadius: topRightRadius
      topLeftRadius: segment.index === 0 || segment.highlighted ? radius : 0
      bottomLeftRadius: topLeftRadius
      color: segment.highlighted ? choice.panel.controlAccent : segment.current ? choice.panel.controlActiveFillColor
        : segment.hovered ? choice.panel.controlHoverFillColor : "transparent"
    }
    contentItem: Text {
      text: segment.text
      textFormat: Text.PlainText
      color: segment.highlighted ? (choice.panel.bar ? choice.panel.bar.background : Commons.Color.background)
        : segment.activeFocus ? choice.panel.controlAccent
        : segment.current ? choice.panel.controlForeground : choice.panel.controlMutedHigh
      font.family: choice.panel.bar ? choice.panel.bar.fontFamily : Commons.Style.font.family
      font.pixelSize: Commons.Style.font.caption
      verticalAlignment: Text.AlignVCenter
      renderType: Text.NativeRendering
    }
  }
}
