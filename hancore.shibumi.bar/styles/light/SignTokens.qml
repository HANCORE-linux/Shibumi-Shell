import QtQuick

// One instance per plate, never share hover or density across outputs.
QtObject {
  required property var palette
  property bool editing: false
  property Item lifted
  // Follow the containing lane when a sign moves between blocks.
  function fits(item, first, last) {
    let y = 0
    for (let p = item; p; p = p.parent) {
      y += p.y
      const v = p.signViewport
      if (v) return !v.interactive || (y + first >= v.contentY && y + last <= v.contentY + v.height)
    }
    return true
  }
  property Item hover
  property Item opened
  readonly property Item hot: editing ? null : opened || hover
  readonly property bool paper: palette?.strips === true
  property real factor: 1
  property real space: 1
  readonly property real zoom: paper ? Math.min(1, factor / .86) : 1
  readonly property real air: (paper ? 29 : 8) * space
  readonly property var seams: paper ? palette.stateService?.paperGaps ?? {} : ({})
  function seam(key) { return seams[key] ? air : 0 }
  function directHit(gap, dy) {
    if (!paper) return Math.abs(dy) <= (gap.end - gap.start) / 2 + 1
    if (gap.gap) return Math.abs(dy) < 4
    if (Math.abs(dy) >= 4 * factor) return false
    // Keep the cut outside the first and last workspace stamps.
    if ((dy > 0 ? gap.key : gap.above) === 'G2' && Math.abs(dy) >= 14.3 * factor - 11 * zoom) return false
    if (gap.above === 'G8.clock' && dy < baselines[3] + date / 2 * zoom - clock) return false
    return rows[gap.key]?.normal !== 33 || dy < 11 * factor - 8.5 * zoom
  }
  readonly property real low: !paper && hot ? palette.fade : 1
  readonly property int startSize: paper ? 17 : 15
  readonly property int logo: paper ? 25 : 21
  readonly property int gap: paper ? 0 : 9
  readonly property int active: 22
  readonly property int occupied: 7
  readonly property real dot: 3.2
  readonly property real grow: 1.6
  readonly property real trayGap: paper ? 27 * factor : pitch
  readonly property int pitch: 28
  readonly property real clock: paper ? 80 * factor : 80
  readonly property real digits: paper ? 18 : 13.5
  readonly property real date: paper ? 12 : 8.2
  readonly property var baselines: paper ? [14,34.5,56,71].map(n => n * factor) : [13,30,49,61]
  readonly property real weather: paper ? 16 * factor : 13
  readonly property int media: 13
  readonly property real symbol: 1.55
  readonly property real pauseX: 2.6
  readonly property real pauseY: 3.2
  readonly property vector4d play: Qt.vector4d(-2.4, -4, 4.2, 0)
  readonly property real startAbove: paper ? 18.5 * factor : 15
  readonly property real startBelow: startAbove
  readonly property int wsAbove: paper ? 0 : 14
  readonly property real weatherAbove: paper ? weather : 21
  readonly property real mediaAbove: paper ? 15 * factor : 15
  readonly property real mediaBelow: mediaAbove
  readonly property real quickBelow: paper ? 14 * factor : 15

  function sign(h) { return { normal: h, height: h * factor, pitch: 0 } }
  readonly property var hardware: { return { height: 30, pitch: 6 } }
  readonly property var system: { return { height: pitch, pitch: 0 } }
  readonly property var rows: paper ? ({
    G4: sign(33), G5: sign(33), G6: sign(33), G7: sign(33), G12: sign(33), G13: sign(33),
    G16: sign(33), G17: sign(33), G18: sign(33), G11: sign(28), G14: sign(28), G15: sign(28)
  }) : ({
    G7: sign(30), G4: hardware, G5: hardware, G16: hardware, G17: hardware, G18: hardware,
    G6: system, G13: system, G12: system, G11: system, G15: system, G14: system
  })
  function unit(id) {
    return rows[id] === hardware ? 'hardware' : rows[id] === system ? 'system'
      : ({G1:'menu', G2:'workspaces', G3:'status', G7:'ai', G8:'clock', G9:'media', G10:'quick'})[id]
  }
  readonly property var joins: palette?.stateService?.config?.v3LightGaps ?? ({})
  readonly property var arcs: palette?.stateService?.config?.v3Arcs ?? ({})
  function source(unit, available) {
    const chosen = arcs[unit]?.source
    return available.includes(chosen) ? chosen : palette.stateService?.arcSources?.[unit]?.find(s => available.includes(s))
  }
  function islands(lanes) {
    const runs = [], gaps = [], cells = {}
    for (const lane of lanes) {
      const block = lane.block || lane, origin = block.y + (lane.block ? lane.y - lane.contentY : 0)
      for (const row of block.layout.rows) for (const c of row.cells) cells[c.modelData] = c
      for (const part of block.layout.pieces) {
        const top = origin + part.y, bottom = origin + part.end, key = part.key
        if (bottom <= lane.y || top >= lane.y + lane.height) continue
        const previous = runs[runs.length-1], start = Math.max(top, lane.y)
        if (previous && start === top && previous.bottom <= top && previous.end === previous.bottom)
          gaps.push({key, start: previous.bottom, end: top, y: (previous.bottom + top)/2})
        runs.push({key, top, bottom, ids: part.ids, unit: unit(key), start, end: Math.min(bottom,lane.y+lane.height)})
      }
    }
    return {runs, gaps, cells}
  }
}
