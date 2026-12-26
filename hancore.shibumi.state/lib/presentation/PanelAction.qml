import QtQuick
import qs.Commons as Commons

Rectangle {
  id: button
  required property var panel
  required property string label
  property string icon: ""
  property bool current: false
  property bool marked: false
  property bool primary: false
  property color captionColor: panel.controlForeground
  property alias captionSize: caption.font.pixelSize
  readonly property bool iconOnly: !!icon
  readonly property bool hovered: enabled && (mouse.containsMouse || activeFocus)
  signal clicked()

  implicitHeight: primary ? 28 : Commons.Style.space(24)
  implicitWidth: iconOnly ? implicitHeight : caption.implicitWidth + Commons.Style.space(18)
  radius: !primary ? panel.controlRadius
    : panel.lightHost ? Commons.Style.space(6) : panel.renderedSurfaceRadius
  activeFocusOnTab: true
  opacity: enabled || panel.paperLift && primary ? 1 : panel.labelOpacity(.42)
  color: primary ? (hovered ? panel.controlPrimaryHoverColor : panel.controlAccent)
    : current ? panel.controlActiveFillColor
    : hovered || marked ? panel.controlHoverFillColor : panel.controlFillColor
  border.width: primary ? 0 : panel.controlBorderWidth
  border.color: current || hovered || marked ? panel.controlAccent : panel.controlBorderColor
  Behavior on color { ColorAnimation { duration: Commons.Style.duration(100) } }
  Behavior on border.color { ColorAnimation { duration: Commons.Style.duration(100) } }

  PanelGlyph {
    width: parent.width
    height: parent.height
    inkAlignment: 0
    text: button.icon
    color: caption.color
  }
  Text {
    id: caption
    visible: !button.iconOnly
    anchors.centerIn: parent
    width: parent.width
    text: button.label
    textFormat: Text.PlainText
    color: button.primary ? (button.panel.bar?.background ?? Commons.Color.background)
      : button.current || button.hovered || button.marked ? button.panel.controlAccent : button.captionColor
    font.family: button.panel.bar ? button.panel.bar.fontFamily : Commons.Style.font.family
    font.pixelSize: button.primary ? 11 : Commons.Style.font.caption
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
  Keys.onSpacePressed: event => { if (!event.isAutoRepeat) activate() }
  Keys.onReturnPressed: event => { if (!event.isAutoRepeat) activate() }
  Keys.onEnterPressed: event => { if (!event.isAutoRepeat) activate() }
  Accessible.role: Accessible.Button
  Accessible.name: label
  Accessible.onPressAction: activate()
}
