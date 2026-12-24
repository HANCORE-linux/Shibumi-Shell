pragma ComponentBehavior: Bound

import QtQuick
import "../../core" as Core
import "Paper.js" as Paper

Item {
  id: block

  required property var bar
  required property string screenName
  required property var entries
  // Value-only State changes must not destroy an open panel.
  readonly property string structure: JSON.stringify(entries.map(e => e.id || ""))
  onStructureChanged: if (marks.paper && marks.sheets.runs.length) marks.reflow.restart()
  required property var marks
  property Flickable viewport
  property bool continuation: false
  readonly property Flickable signViewport: viewport
  readonly property var layout: measure()
  onLayoutChanged: if (marks.paper) Qt.callLater(marks.settle)
  readonly property real pivot: layout.pivot
  implicitHeight: layout.height

  // Only height determines participation. Width is an output: neighbouring
  // signs share a boundary halfway between strokes, outer cells reach the rim.
  function measure() {
    const rows = [], places = []
    for (const cell of children) {
      if (!cell.item || !Number.isFinite(cell.demand) || cell.demand <= 0) continue
      const pitch = cell.lightRow?.pitch || 0
      let row = rows[rows.length - 1]
      if (!row || !pitch || pitch !== row.pitch) {
        row = { pitch, cells: [], height: 0 }
        rows.push(row)
      }
      row.cells.push(cell)
      row.height = Math.max(row.height, cell.demand)
    }
    const pieces = []
    let gaps = 0, compactInk = 0
    let y = 0, pivot = -1, normal = 0, anchor = -1, previous = ''
    for (const row of rows) {
      const first = row.cells[0], id = first.modelData
      let pad = marks.paper || !y ? 0 : previous === 'G1' && id === 'G2' ? marks.wsY - marks.wsAbove - marks.start - marks.startBelow
        : 0
      if (marks.paper) {
        let pos = y
        for (const [key, size] of Paper.parts(first)) {
          const boundary = !pos && !continuation
          const gap = Math.max(boundary ? 1 : 0, marks.seams[key] || 0)
          if (gap && !boundary) {
            gaps += 29
            if (pos === y) pad = marks.air
            pos += marks.air
          }
          const end = pos + size * marks.factor
          pieces.push({ key, gap, y: pos, end })
          pos = end
          compactInk += size
        }
      } else {
        gaps += first.lightRow?.gaps ?? 0
        compactInk += pad + (first.lightRow?.compactInk ?? row.height)
      }
      y += pad
      row.y = y
      normal += pad
      previous = id
      for (let i = 0; i < row.cells.length; ++i) {
        const cell = row.cells[i]
        const top = y + (row.height - cell.demand) / 2
        const x = width / 2 + (i - (row.cells.length - 1) / 2) * row.pitch
        const left = i ? x - row.pitch / 2 : 0
        const right = i + 1 < row.cells.length ? x + row.pitch / 2 : width
        places[cell.index] = { top, left, width: right - left, peers: row.cells }
        if (cell.modelData === "G8") {
          pivot = top + (cell.widget?.sideClockCenter ?? cell.height / 2)
          anchor = normal + (cell.widget?.normalClockCenter ?? cell.height / 2)
        }
      }
      if (!marks.paper) normal += first.lightRow?.normal ?? first.widget?.normalSignHeight ?? row.height
      y += row.height
    }
    return { rows, places, pieces, gaps, compactInk, height: y, pivot: pivot < 0 ? y / 2 : pivot,
      normal, anchor: anchor < 0 ? normal / 2 : anchor }
  }

  Repeater {
    model: JSON.parse(block.structure)
    delegate: Loader {
      id: cell
      required property int index
      required property string modelData
      readonly property var widget: item?.contentItem?.primaryWidget
      readonly property var m: block.marks
      readonly property var lightRow: m.rows[modelData]
      readonly property real demand: lightRow ? (widget?.visible ? lightRow.height : 0) : height
      readonly property var place: block.layout.places[index]
      readonly property real hitWidth: place?.width ?? block.width
      property Item meter
      readonly property bool whole: lightRow && block.viewport?.interactive
        ? block.y + y >= block.viewport.contentY - 0.001
          && block.y + y + height <= block.viewport.contentY + block.viewport.height + 0.001
        : modelData !== 'G1' || m.fits(cell, m.startAbove - m.logo / 2, m.startAbove + m.logo / 2)
      enabled: whole
      readonly property bool inBow: lightRow === m.hardware
      z: bow.active ? 1 : 0
      Loader {
        id: bow
        active: cell.inBow && cell.place?.peers[0] === cell
        width: block.width; height: cell.height
        z: 1
        // The meter lends the row its renderer without a cross-plugin import.
        sourceComponent: active ? cell.meter?.bow ?? null : null
      }
      // Ui.WidgetButton consumes even unassigned wheels. Let those buttons
      // scroll a cramped block without stealing volume, brightness or AI.
      function scrollBy(delta) {
        const v = block.viewport
        if (v?.interactive) v.contentY = Math.max(0, Math.min(v.end, v.contentY - delta / 120 * 2 * m.pitch))
      }
      opacity: !whole ? 0 : !meter && m.lifted === cell ? m.palette.fade : 1
      x: place?.left ?? 0
      y: place?.top || 0
      sourceComponent: Core.GroupSlot {
        enabled: !cell.inBow
        bar: block.bar
        groupId: cell.modelData
        screenName: block.screenName
      }
    }
  }
}
