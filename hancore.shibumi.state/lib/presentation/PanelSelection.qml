pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import qs.Commons as Commons

Item {
  id: choice
  required property var panel
  property string first
  property string second
  property bool secondSelected
  property bool firstEnabled: true
  property bool secondEnabled: true
  property var labels: [first, second]
  property var accessibleLabels: labels
  property int currentIndex: secondSelected ? 1 : 0
  signal indexSelected(int index)
  signal selected(bool second)

  implicitHeight: Commons.Style.space(20)
  implicitWidth: options.width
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
    height: choice.height
    padding: 0
    // Keep the old hit width including the space removed from CPU captions.
    TextMetrics {
      id: target
      text: choice.accessibleLabels[segment.index]
      font.family: caption.font.family; font.pixelSize: Commons.Style.font.caption
      renderType: Text.NativeRendering
    }
    leftPadding: Commons.Style.space(16) + Math.max(0, Math.ceil(target.advanceWidth) - implicitContentWidth)
    Accessible.name: choice.accessibleLabels[index]
    hoverEnabled: true
    opacity: enabled ? 1 : choice.panel.labelOpacity(.42)
    Accessible.role: Accessible.RadioButton
    Accessible.checked: current
    onClicked: {
      choice.indexSelected(index)
      if (choice.labels.length === 2) choice.selected(index === 1)
    }
    Keys.onReturnPressed: click()
    Keys.onEnterPressed: click()
    HoverHandler { cursorShape: Qt.PointingHandCursor }
    background: Item {
      Rectangle {
        visible: segment.current
        anchors.right: parent.right; anchors.bottom: parent.bottom
        width: segment.contentItem.implicitWidth; height: 1.5
        color: choice.panel.controlAccent
      }
      Rectangle {
        visible: segment.visualFocus
        x: segment.leftPadding - width - 3; anchors.verticalCenter: parent.verticalCenter
        width: 4; height: width; radius: 2; color: choice.panel.controlAccent
      }
    }
    contentItem: PanelGlyph {
      id: caption
      inkAlignment: Text.AlignRight
      text: segment.text
      textFormat: Text.PlainText
      color: segment.current ? choice.panel.controlForeground : segment.hovered
        ? Qt.tint(choice.panel.controlMutedHigh, Commons.Util.alpha(choice.panel.controlForeground, 0.5))
        : choice.panel.controlMutedHigh
      font.family: choice.panel.bar ? choice.panel.bar.fontFamily : Commons.Style.font.family
      font.pixelSize: Commons.Style.font.caption
    }
  }
}
