pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons as Commons

Item {
  id: action
  required property Item page
  property alias text: caption.text
  property alias font: caption.font
  property real prefix: 0
  readonly property real wordWidth: caption.implicitWidth + Commons.Style.space(4)
  readonly property bool hovered: pointer.containsMouse
  signal clicked()

  width: wordWidth + prefix
  height: parent.height
  Rectangle {
    anchors.fill: parent; anchors.topMargin: Commons.Style.space(6); anchors.bottomMargin: anchors.topMargin
    visible: action.activeFocus; color: 'transparent'; border.color: action.page.foreground; radius: 3
  }
  activeFocusOnTab: true
  Accessible.role: Accessible.Button
  Accessible.onPressAction: activate()
  function activate() {
    if (!visible || !enabled) return
    forceActiveFocus()
    clicked()
  }
  Keys.onPressed: event => {
    if (![Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key)) return
    event.accepted = true
    if (!event.isAutoRepeat) activate()
  }
  Text {
    id: caption
    anchors.centerIn: parent
    anchors.horizontalCenterOffset: action.prefix / 2
    color: action.page.foreground
    font.family: action.page.controller.marketFont
    font.pixelSize: Commons.Style.font.caption * action.page.uiScale
    font.underline: !action.Accessible.checkable
    opacity: action.hovered || action.activeFocus || action.Accessible.checked ? 1 : .62
  }
  MouseArea {
    id: pointer
    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
    onClicked: action.activate()
  }
}
