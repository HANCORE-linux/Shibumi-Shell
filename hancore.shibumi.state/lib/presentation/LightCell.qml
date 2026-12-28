pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons as Commons

Item {
  id: cell
  required property var m
  property bool open: false
  readonly property var dye: m?.palette?.signs
  readonly property bool hovered: pointer.hovered && !m?.cutting
  property real heat: !m?.paper && m?.hot === cell ? 1 : 0
  // An IPC/key open has no hover transition to finish. Paint the selected
  // sign once rather than redrawing every stroke alongside the unfolding card.
  component Fade: Behavior {
    onTargetValueChanged: enabled = !cell.m?.opened || !!cell.m.hover
    NumberAnimation { duration: Commons.Style.duration?.(180) ?? 180; easing.type: Easing.OutCubic }
  }
  Fade on heat {}
  opacity: open || hovered ? 1 : m?.low ?? 1
  Fade on opacity {}
  HoverHandler {
    id: pointer
    // Loaded ink sits above its sibling mouse area. Observe their common
    // parent so the area still receives hover and controls the cursor.
    parent: cell.parent instanceof Loader ? cell.parent.parent : cell
    blocking: false
  }
  onHoveredChanged: if (m && (hovered || m.hover === cell)) m.hover = hovered ? cell : null
  onOpenChanged: if (m && (open || m.opened === cell)) m.opened = open ? cell : null
  Component.onCompleted: if (m && open) m.opened = cell
}
