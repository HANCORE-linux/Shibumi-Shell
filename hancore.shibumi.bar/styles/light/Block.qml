pragma ComponentBehavior: Bound

import QtQuick
import "../../core" as Core

Item {
  id: block

  required property var bar
  required property string screenName
  required property var entries
  // Value-only State changes must not destroy an open panel.
  readonly property string structure: JSON.stringify(entries.map(e => e.id || ""))
  required property var marks
  property bool legacy: false
  readonly property real gap: legacy ? 5 : 0
  readonly property var layout: measure()
  readonly property real pivot: layout.pivot
  implicitHeight: layout.height
  transformOrigin: Item.Top

  // Measure untransformed slots only. A cell opts into a shared row by
  // supplying its own narrow hit width; old full-width providers stack.
  function measure() {
    const rows = [], places = []
    for (const cell of children) {
      if (!cell.item || cell.height <= 0 || cell.width <= 0) continue
      const pitch = cell.pitch
      let row = rows[rows.length - 1]
      if (!row || !pitch || pitch !== row.pitch) {
        row = { pitch, cells: [], height: 0 }
        rows.push(row)
      }
      row.cells.push(cell)
      row.height = Math.max(row.height, cell.foreign ? marks.pitch : cell.height * cell.fit)
    }
    let y = 0, pivot = -1, normal = 0, anchor = -1, previous = ''
    for (const row of rows) {
      const first = row.cells[0], id = first.modelData
      const pad = !y ? 0 : previous === 'G1' && id === 'G2' ? marks.wsY - marks.wsAbove - marks.start - marks.startBelow
        : previous === 'G8' ? marks.mediaGap - marks.mediaAbove - marks.clockPad
        : first.foreign && previous === 'G3' ? 3 : gap
      y += pad
      normal += pad
      previous = id
      for (let i = 0; i < row.cells.length; ++i) {
        const cell = row.cells[i]
        const top = y + (row.height - cell.height * cell.fit) / 2
        const offset = (i - (row.cells.length - 1) / 2) * row.pitch
        places[cell.index] = { top, offset }
        if (cell.modelData === "G8") {
          pivot = top + (cell.widget?.sideClockCenter ?? cell.height / 2) * cell.fit
          anchor = normal + (cell.widget?.normalClockCenter ?? cell.height / 2)
        }
      }
      normal += first.widget?.normalSignHeight ?? row.height
      y += row.height
    }
    return { places, height: y, pivot: pivot < 0 ? y / 2 : pivot,
      normal, anchor: anchor < 0 ? normal / 2 : anchor }
  }

  Repeater {
    model: JSON.parse(block.structure)
    delegate: Loader {
      id: cell
      required property int index
      required property string modelData
      readonly property var widget: modelData ? item?.contentItem?.primaryWidget : item?.activeItem
      readonly property real pitch: !widget?.sideCellWidth ? 0
        : ["G4", "G5", "G16", "G17", "G18"].includes(modelData) && width <= 7.6 ? 7.6
        : ["G6", "G13"].includes(modelData) && width <= 14 ? 14 : 0
      readonly property bool foreign: !modelData || modelData.startsWith('G:')
      readonly property real fit: Math.min(foreign ? block.marks.pitch / Math.max(1, height) : 1,
        block.width / Math.max(1, width))
      readonly property bool interim: foreign || block.legacy
      readonly property bool whole: foreign ? block.marks.fits(cell, 0, height * fit)
        : modelData !== 'G1' || block.marks.fits(cell, block.marks.startAbove - block.marks.logo / 2,
          block.marks.startAbove + block.marks.logo / 2)
      enabled: whole
      HoverHandler { id: pointer; enabled: cell.interim; blocking: false }
      readonly property bool open: interim && !!widget?.opened
      onOpenChanged: if (open || block.marks.opened === cell) block.marks.opened = open ? cell : null
      readonly property bool hovered: pointer.hovered
      onHoveredChanged: if (hovered || block.marks.hover === cell) block.marks.hover = hovered ? cell : null
      property real dim: !interim || open || hovered ? 1 : block.marks.low
      Behavior on dim { NumberAnimation { duration: 180 } }
      opacity: whole ? dim : 0
      readonly property var place: block.layout.places[index]
      x: (block.width - width * fit) / 2 + (place?.offset || 0)
      y: place?.top || 0
      transformOrigin: Item.TopLeft
      scale: fit
      sourceComponent: modelData ? group : extra
      Component {
        id: group
        Core.GroupSlot {
          bar: block.bar
          groupId: cell.modelData
          screenName: block.screenName
        }
      }
      Component {
        id: extra
        Core.WidgetSlot {
          bar: block.bar
          entry: block.entries[cell.index]?.entry ?? null
          region: "left-extra"
          screenName: block.screenName
        }
      }
    }
  }
}
