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
  acceptedButtons: Qt.AllButtons
  preventStealing: true
  focus: true
  Keys.onEscapePressed: session.setEditing(false)
  Component.onCompleted: {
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
    value: editor.session.ghostImageGrab ? editor.session.sourceItem : null
  }
  Rectangle {
    objectName: 'shibumi-editing-frame'
    anchors.fill: parent
    color: 'transparent'
    border.width: 1
    border.color: editor.plate.bar.urgent
    SequentialAnimation on opacity {
      running: (Commons.Style.duration?.(900) ?? 900) > 0
      loops: Animation.Infinite
      NumberAnimation { from: 1; to: 0.45; duration: 900; easing.type: Easing.InOutSine }
      NumberAnimation { from: 0.45; to: 1; duration: 900; easing.type: Easing.InOutSine }
    }
  }

  function laneAt(y) {
    return lanes.find(v => y >= v.y && y < v.y + v.height) || null
  }
  function localY(v) { return mouseY - v.y + v.contentY - v.block.y }
  property point origin
  onPressed: event => {
    origin = Qt.point(event.x, event.y)
    const v = laneAt(event.y)
    if (!v || event.button !== Qt.LeftButton) return
    const y = localY(v)
    const row = v.block.layout.rows.find(r => y >= r.y && y < r.y + r.height)
    const cell = row?.cells.find(c => event.x >= c.place.left && event.x < c.place.left + c.hitWidth)
    if (!cell?.whole) return
    const p = mapToItem(null, event.x, event.y)
    session.begin(cell.modelData, cell, p.x, p.y)
  }
  onPositionChanged: event => {
    if (!session.active) return
    const p = mapToItem(null, event.x, event.y)
    session.move(p.x, p.y)
  }
  onCanceled: session.cancel()
  onReleased: {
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
    event.accepted = true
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
