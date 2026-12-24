import QtQuick

Item {
  id: cell
  required property var m
  property bool open: false
  // Compare with the last painted value, not the last sample. Small changes
  // accumulate without making a shader uniform dirty on every telemetry tick.
  property real fraction: 0
  property real travel: 0
  property real painted: 0
  function sample() {
    const v = Math.max(0, Math.min(1, fraction || 0))
    if (!painted || !v || v === 1 || Math.abs(v - painted) * travel * (Window.window?.devicePixelRatio || 1) >= 1)
      painted = v
  }
  onFractionChanged: sample()
  onTravelChanged: sample()
  readonly property bool hovered: pointer.hovered
  property real heat: m?.hot === cell ? 1 : 0
  Behavior on heat { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
  opacity: open || hovered ? 1 : m?.low ?? 1
  Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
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
