pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons as Commons

MouseArea {
  id: editor
  required property var plate
  required property var lanes
  readonly property var session: plate.layoutSession
  readonly property var marks: plate.signTokens
  readonly property var lane: laneAt(mouseY)
  required property point pointer
  readonly property bool editing: marks.editing
  enabled: editing || !!selected
  acceptedButtons: editing ? Qt.AllButtons : Qt.LeftButton
  hoverEnabled: true
  preventStealing: true
  focus: editing
  Keys.onEscapePressed: session.setEditing(false)
  onFocusChanged: if (editing && focus) {
    plate.bar.hideTooltip(null)
    plate.bar.dismissActivePopout(plate.screenName)
    forceActiveFocus()
  }
  Connections {
    target: editor.plate.bar
    function onBarHiddenChanged() { editor.session.setEditing(false) }
    function onPositionChanged() { editor.session.setEditing(false) }
  }
  Binding {
    target: editor.marks
    property: 'lifted'
    value: editor.session.ghostImageGrab || editor.session.ghostComponent ? editor.session.sourceItem : null
  }
  Rectangle {
    objectName: 'shibumi-editing-frame'
    visible: editor.editing && !editor.marks.paper
    anchors.fill: parent
    color: 'transparent'
    border.width: 1
    border.color: editor.plate.bar.urgent
    SequentialAnimation on opacity {
      running: editor.editing && !editor.marks.paper && (Commons.Style.duration?.(900) ?? 900) > 0
      loops: Animation.Infinite
      NumberAnimation { from: 1; to: 0.45; duration: 900; easing.type: Easing.InOutSine }
      NumberAnimation { from: 0.45; to: 1; duration: 900; easing.type: Easing.InOutSine }
    }
  }

  // Keep the click target under a stationary pointer through compression,
  // including when the chosen gap jumps to the other side of a sign.
  property var pin
  property var pressedGap
  readonly property var gaps: marks.sheets.gaps
  function near(y) {
    if (pin) return gaps.find(g => g.key === pin.key)
    let best = null, distance = marks.paper ? 10 : Infinity
    for (const gap of gaps) {
      const d = Math.abs(gap.y - y)
      if (d < distance && ((editing && marks.paper) || marks.directHit(gap, y - gap.y))) { best = gap; distance = d }
    }
    return best
  }
  // Observe passively until the pointer rests. A moving pointer belongs to the signs.
  property bool rested: false
  PointHandler { id: contact; parent: editor.parent; enabled: !editor.editing; acceptedButtons: Qt.AllButtons }
  Timer { id: dwell; interval: 150; running: !editor.editing; onTriggered: editor.rested = !contact.active }
  // A hand trembles: small moves neither restart the wait nor drop the scissors.
  property point anchor
  onPointerChanged: {
    if (editing || Math.hypot(pointer.x - anchor.x, pointer.y - anchor.y) < (selected ? 5 : 2.5)) return
    rested = false; pin = null; anchor = pointer; dwell.restart()
  }
  readonly property var selected: session.active || session.returning ? null
    : editing ? (containsMouse ? near(mouseY) : null) : rested ? near(anchor.y) : null
  onExited: pin = null
  cursorShape: selected ? Qt.PointingHandCursor : Qt.ArrowCursor
  Repeater {
    model: editor.editing ? editor.gaps.length : editor.selected ? 1 : 0
    delegate: Item {
      id: seam
      required property int index
      readonly property var part: editor.editing ? editor.gaps[index] : editor.selected
      readonly property bool hot: !!part && part === editor.selected
      x: editor.width/2
      y: !part ? 0 : editor.marks.paper || !hot || part.end-part.start < 14 ? part.y
        : Math.max(part.start+4, Math.min(part.end-4, editor.editing ? editor.mouseY : editor.anchor.y))
      Row {
        visible: seam.hot || !seam.part?.gap
        anchors.centerIn: parent; spacing: 3
        Repeater {
          model: 6
          Rectangle {
            width: 2.5; height: 1
            color: seam.hot ? editor.marks.palette.accent : editor.marks.palette.track
          }
        }
      }
      Rectangle {
        visible: seam.hot
        x: editor.plate.bar.position === 'right' ? -42 : 22; y: -10
        width: 20; height: 20; radius: 10; color: editor.marks.palette.accent
        Text {
          anchors.centerIn: parent; textFormat: Text.PlainText
          font.family: editor.plate.bar.fontFamily; font.pixelSize: 12
          text: String.fromCodePoint(seam.part?.gap === 2 ? 0xF0339 : 0xF0190)
          color: editor.marks.palette.plate
        }
      }
    }
  }

  function laneAt(y) {
    return lanes.find(v => y >= v.y && y < v.y + v.height) || null
  }
  function localY(v) { return mouseY - v.y + v.contentY - v.block.y }
  property point origin
  onPressed: event => {
    origin = Qt.point(event.x, event.y)
    pressedGap = event.button !== Qt.LeftButton ? null : editing ? near(event.y) : selected
    if (!editing) event.accepted = !!pressedGap
    else if (!pressedGap && event.button === Qt.LeftButton) beginMove('')
  }
  function beginMove(fallback) {
    const v = laneAt(origin.y)
    const y = v ? origin.y - v.y + v.contentY - v.block.y : 0
    const row = v?.block.layout.rows.find(r => y >= r.y && y < r.y + r.height)
    const slot = row?.pitch ? Math.floor((origin.x-width/2)/row.pitch + row.cells.length/2) : 0
    let cell = row?.cells[Math.max(0, Math.min(row.cells.length-1, slot))]
    if (!cell && fallback) {
      for (const lane of lanes) for (const r of lane.block.layout.rows)
        if (r.cells[0].modelData === fallback) cell = r.cells[0]
    }
    if (!cell?.whole) return
    const p = mapToItem(null, origin.x, origin.y)
    session.begin(cell.modelData, cell, p.x, p.y)
  }
  onPositionChanged: event => {
    if (pin && Math.hypot(event.x - pin.x, event.y - pin.y) >= 9) pin = null
    if (pressedGap && Math.hypot(event.x - origin.x, event.y - origin.y) >= 3) {
      const id = pressedGap.key.split('.')[0]
      pressedGap = pin = null
      if (editing) beginMove(id)
      else rested = false
    }
    if (!session.active) return
    const p = mapToItem(null, event.x, event.y)
    session.move(p.x, p.y)
  }
  onCanceled: { pressedGap = pin = null; session.cancel() }
  onReleased: {
    const moved = Math.hypot(mouseX - origin.x, mouseY - origin.y) >= 3
    if (pressedGap && (editing || (pressedGap === selected && !moved))) {
      const gap = pressedGap
      pressedGap = null
      if (!pin) pin = {key: gap.key, x: origin.x, y: origin.y}
      if (marks.paper) marks.palette.stateService.cyclePaperGap(gap.key, gap.boundary)
      else marks.palette.stateService.setLightGap(gap.key, marks.joins[gap.key] !== 0)
      return
    }
    if (!session.active) return
    const t = target
    if (!t) {
      if (Commons.Style.reduceMotion) session.cancel()
      else session.drop()
      return
    }
    const id = session.sourceGroupId
    session.cancel()
    plate.bar.layoutController.insertSign(plate.blocks, id, t.region, t.index)
  }
  onWheel: event => {
    event.accepted = editing
    pin = null
    if (!editing) return
    const v = laneAt(event.y)
    if (v?.interactive && !session.active)
      v.contentY = Math.max(0, Math.min(v.end, v.contentY - event.angleDelta.y / 3))
  }
  readonly property int direction: !session.active || !containsMouse || !lane?.interactive ? 0
    : mouseY < lane.y + 20 && lane.contentY > 0 ? -1
    : mouseY > lane.y + lane.height - 20 && lane.contentY < lane.end ? 1 : 0
  FrameAnimation {
    running: editor.direction !== 0
    onTriggered: {
      const v = editor.lane
      v.contentY = Math.max(0, Math.min(v.end, v.contentY + editor.direction * Math.min(frameTime, 0.05) * 260))
    }
  }

  // In free space reserve a short landing zone at either end of the
  // centre. On a packed plate the two clock halves still reach both gaps.
  readonly property var target: {
    if (!session.active || mouseX < 0 || mouseX >= width || mouseY < 0 || mouseY >= height
        || Math.abs(mouseX - origin.x) + Math.abs(mouseY - origin.y) < 3) return null
    const [top, before, after, bottom] = lanes
    let v = lane
    if (!v) v = mouseY < height / 2 ? before : after
    if (v === top && mouseY >= Math.max(top.block.y + top.block.height, before.y - 16)) v = before
    if (v === bottom && mouseY < bottom.y + Math.min(bottom.block.y, 16)) v = after
    const region = v === top ? 'left' : v === bottom ? 'right' : 'center'
    const offset = v === after ? plate.pivotIndex + 1 : 0
    const y = localY(v), rows = v.block.layout.rows
    function gap(i, dy, x = width / 2, upright = false) {
      return { region, index: offset + i, upright, x,
        y: Math.min(height - 3, v.y + v.height, Math.max(3, v.y, mouseY + dy - y)) }
    }
    for (const row of rows) {
      const mid = row.y + row.height / 2
      if (row.pitch && row.pitch === session.sourceItem?.lightRow?.pitch && Math.abs(y - mid) < row.height / 3) {
        const first = width / 2 - row.pitch * row.cells.length / 2
        const i = Math.max(0, Math.min(row.cells.length, Math.round((mouseX - first) / row.pitch)))
        const index = i < row.cells.length ? row.cells[i].index : row.cells[i - 1].index + 1
        return gap(index, mid, first + i * row.pitch, true)
      }
      if (y < mid) return gap(row.cells[0].index, row.y)
    }
    return gap(v.entries.length, v.block.height)
  }
  Rectangle {
    visible: !!editor.target
    color: editor.plate.bar.urgent
    width: editor.target?.upright ? 2.5 : 22
    height: editor.target?.upright ? 22 : 2.5
    radius: 1.25
    x: (editor.target?.x ?? 0) - width / 2
    y: (editor.target?.y ?? 0) - height / 2
  }
}
