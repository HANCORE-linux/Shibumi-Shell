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
  onLayoutChanged: Qt.callLater(marks.settle)
  readonly property real pivot: layout.pivot
  implicitHeight: layout.height

  // Only height determines participation. All hardware owners keep the
  // same anchor; only the layout editor distinguishes individual slots.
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
    let y = 0, pivot = -1
    for (const [index, row] of rows.entries()) {
      const first = row.cells[0], id = first.modelData
      let pad = 0, tail = 0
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
        const system = first.lightRow === marks.system
        const same = system && rows[index-1]?.cells[0].lightRow === marks.system
        const more = system && rows[index+1]?.cells[0].lightRow === marks.system
        if (!same) {
          if (y || continuation) { y += marks.air; gaps += 8 }
          pieces.push({ key: id, y, ids: [] })
        }
        if (system) { pad = same ? 0 : more ? 6 : 1; tail = more ? 0 : same ? 6 : 1 }
        if (id === 'G3') pad = tail = row.height > marks.pitch ? 5 : 1
        const part = pieces[pieces.length-1]
        part.ids.push(...row.cells.map(c => c.modelData))
        part.end = y + pad + row.height + tail
        compactInk += pad + row.height + tail
      }
      y += pad
      row.y = y
      for (const cell of row.cells) {
        const top = y + (row.height - cell.demand) / 2
        places[cell.index] = { top, peers: row.cells }
        if (cell.modelData === 'G8') pivot = top + (marks.paper ? cell.widget?.sideClockCenter ?? cell.height / 2 : cell.height / 2)
      }
      y += row.height + tail
    }
    return { rows, places, pieces, gaps, compactInk, height: y, pivot: pivot < 0 ? y / 2 : pivot }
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
      readonly property real hitWidth: block.width
      property Item meter
      readonly property bool whole: lightRow && block.viewport?.interactive
        ? block.y + y >= block.viewport.contentY - 0.001
          && block.y + y + height <= block.viewport.contentY + block.viewport.height + 0.001
        : modelData !== 'G1' || m.fits(cell, m.startAbove - m.logo / 2, m.startAbove + m.logo / 2)
      enabled: whole
      readonly property bool grouped: lightRow === m.hardware
      z: grouped && place?.peers[0] === cell ? 1 : 0
      // Ui.WidgetButton consumes even unassigned wheels. Let those buttons
      // scroll a cramped block without stealing volume, brightness or AI.
      function scrollBy(delta) {
        const v = block.viewport
        if (v?.interactive) v.contentY = Math.max(0, Math.min(v.end, v.contentY - delta / 120 * 2 * m.pitch))
      }
      opacity: !whole ? 0 : m.lifted === cell ? m.palette.fade : 1
      y: place?.top || 0
      sourceComponent: Core.GroupSlot {
        enabled: !cell.grouped
        bar: block.bar
        groupId: cell.modelData
        screenName: block.screenName
      }
    }
  }
}
