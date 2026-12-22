import QtQuick
import qs.Commons as Commons

Rectangle {
  id: button
  required property var panel
  required property string label
  property string icon: ""
  property bool current: false
  property bool link: false
  property color captionColor: link ? panel.controlMutedHigh : panel.controlForeground
  property alias captionSize: caption.font.pixelSize
  readonly property bool iconOnly: !!icon && !link
  readonly property bool hovered: enabled && (mouse.containsMouse || activeFocus)
  signal clicked()

  implicitHeight: Commons.Style.space(24)
  implicitWidth: iconOnly ? implicitHeight : caption.implicitWidth + Commons.Style.space(18)
  radius: panel.controlRadius
  activeFocusOnTab: true
  opacity: enabled ? 1 : 0.42
  color: link ? "transparent" : current ? panel.controlActiveFillColor
    : hovered ? panel.controlHoverFillColor : panel.controlFillColor
  border.width: link ? 0 : panel.controlBorderWidth
  border.color: current || hovered ? panel.controlAccent : panel.controlBorderColor
  Behavior on color { ColorAnimation { duration: Commons.Style.duration(100) } }
  Behavior on border.color { ColorAnimation { duration: Commons.Style.duration(100) } }

  PanelGlyph {
    width: button.link ? parent.width - caption.width - Commons.Style.space(4) : parent.width
    height: parent.height
    inkAlignment: button.link ? Text.AlignRight : 0
    text: button.icon
    color: caption.color
  }
  Text {
    id: caption
    visible: !button.iconOnly
    anchors.verticalCenter: parent.verticalCenter
    anchors.right: parent.right
    anchors.rightMargin: button.link ? -1 / (Window.window?.devicePixelRatio ?? 1) : 0
    width: button.link ? implicitWidth : parent.width
    text: button.label
    textFormat: Text.PlainText
    color: button.current || button.hovered ? button.panel.controlAccent
      : button.captionColor
    font.family: button.panel.bar ? button.panel.bar.fontFamily : Commons.Style.font.family
    font.pixelSize: Commons.Style.font.caption
    horizontalAlignment: Text.AlignHCenter
    renderType: Text.NativeRendering
  }
  ShibumiPanelToolTip {
    panel: button.panel
    visible: button.iconOnly && mouse.containsMouse
    text: button.label
    Component.onCompleted: contentItem.textFormat = Text.PlainText
  }
  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: button.activate()
  }
  function activate() {
    if (!enabled) return false
    clicked()
    return true
  }
  Keys.onSpacePressed: activate()
  Keys.onReturnPressed: activate()
  Keys.onEnterPressed: activate()
  Accessible.role: Accessible.Button
  Accessible.name: label
  Accessible.onPressAction: activate()
}
