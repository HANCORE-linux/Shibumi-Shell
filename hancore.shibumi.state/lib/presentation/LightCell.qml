import QtQuick

Item {
  id: cell
  required property var m
  property bool open: false
  readonly property bool hovered: pointer.hovered
  property real heat: m?.hot === cell ? 1 : 0
  Behavior on heat { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
  opacity: open || hovered ? 1 : m?.low ?? 1
  Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
  HoverHandler { id: pointer; blocking: false }
  onHoveredChanged: if (m && (hovered || m.hover === cell)) m.hover = hovered ? cell : null
  onOpenChanged: if (m && (open || m.opened === cell)) m.opened = open ? cell : null
  Component.onCompleted: if (m && open) m.opened = cell
}
