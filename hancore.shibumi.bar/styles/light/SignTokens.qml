import QtQuick

// One instance per plate, never share hover or density across outputs.
QtObject {
  required property var palette
  required property bool mini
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
  readonly property real air: 29 * space
  readonly property var seams: paper ? palette.stateService?.paperGaps ?? {} : ({})
  function seam(key) { return seams[key] ? air : 0 }
  function directHit(gap, dy) {
    if (gap.gap) return Math.abs(dy) < 4
    if (Math.abs(dy) >= 4 * factor) return false
    // Keep the cut outside the first and last workspace stamps.
    if ((dy > 0 ? gap.key : gap.above) === 'G2' && Math.abs(dy) >= 14.3 * factor - 11 * zoom) return false
    if (gap.above === 'G8.clock' && dy < baselines[3] + date / 2 * zoom - clock) return false
    return rows[gap.key]?.normal !== 33 || dy < 11 * factor - 8.5 * zoom
  }
  readonly property real low: !paper && hot ? palette.fade : 1
  readonly property int start: 32
  readonly property int startSize: paper ? 17 : 16
  readonly property int logo: paper ? 25 : 24
  readonly property int wsY: 64
  readonly property int longGap: paper ? 0 : 10
  readonly property int gap: mini ? 8 : longGap
  readonly property int longActive: 26
  readonly property int active: mini ? 22 : longActive
  readonly property int occupied: 9
  readonly property int dot: 5
  readonly property real grow: 1.6
  readonly property int longUpdateGap: 17
  readonly property int longBellGap: 30
  readonly property int updateGap: mini ? 15 : longUpdateGap
  readonly property int bellGap: mini ? 22 : longBellGap
  readonly property real trayGap: paper ? 27 * factor : mini ? 22 : 29
  readonly property int pitch: 26
  readonly property int longClock: 104
  readonly property real clock: paper ? 80 * factor : mini ? 66 : longClock
  readonly property int radius: 17
  readonly property real stroke: 3.4
  readonly property real digits: paper ? 18 : 15.5
  readonly property real date: paper ? 12 : 8.5
  readonly property var baselines: paper ? [14,34.5,56,71].map(n => n * factor) : mini ? [23.5, 42.5] : [29.5, 48.5, 67.5, 78.5]
  readonly property real weather: paper ? 16 * factor : 24
  readonly property int mediaGap: 30
  readonly property int media: 13
  readonly property real symbol: 2.2
  readonly property real pauseX: 2.6
  readonly property real pauseY: 3.2
  readonly property vector4d play: Qt.vector4d(-1.9, -3.4, 3.3, 0)
  readonly property int longQuickGap: 39
  readonly property int quickGap: mini ? 30 : longQuickGap
  // Hit extents, independent of the ink. Adjacent cells share one boundary.
  readonly property real startAbove: paper ? 18.5 * factor : 18
  readonly property real startBelow: paper ? startAbove : 20
  readonly property int wsAbove: paper ? 0 : 10
  readonly property int updateAbove: mini ? 11 : statusBelow
  readonly property int statusBelow: 14
  readonly property int clockPad: paper ? 0 : 4
  readonly property real weatherAbove: paper ? weather : 17
  readonly property real mediaAbove: paper ? 15 * factor : 22
  readonly property int longMediaBelow: 19
  readonly property real mediaBelow: paper ? mediaAbove : mini ? 16 : longMediaBelow
  readonly property real quickBelow: paper ? 14 * factor : 13

  readonly property int foot: 5

  // Divide each Y gap once between adjoining hit cells. In compact mode
  // only gaps compress further; the foot and line lengths stay fixed.
  property real compactGapScale: 0.64
  // Bottom gets its guaranteed share or everything left by after. Solve
  // both fits for the common scale without reading either scaled height.
  function fitGaps(room, pad, after, bottom) {
    if (!bottom.gaps) return 0.64
    const fixed = foot + bottom.compactInk + 0.001
    const share = (Math.min(room / 2, bottom.normal + foot) - fixed) / bottom.gaps
    const joint = (room - pad - after.compactInk - fixed) / (after.gaps + bottom.gaps)
    return Math.max(0.45, Math.min(0.64, Math.max(share, joint)))
  }
  function row(normal, compactInk, pitch = 0) {
    const gaps = normal - compactInk
    return { pitch, height: compactInk + gaps * (mini ? compactGapScale : 1), gaps, compactInk, normal }
  }
  // Preserve the five editor/keyboard anchors; pointer selection uses sector().
  readonly property var hardware: row(36, 24, 7.6)
  // Extend the outer sectors to the edges. Below the hub, use the
  // horizontal axis so the centre never flips to the opposite side.
  function sector(dx, up, count) {
    const angle = Math.atan2(dx, Math.max(.001, up))
    return Math.max(0, Math.min(count - 1, Math.floor(angle / .6 + count / 2)))
  }
  readonly property var controls: row(78, 72, 13.4)
  function sign(h) { return { normal: h, height: h * factor, pitch: 0 } }
  readonly property var rows: paper ? ({
    G4: sign(33), G5: sign(33), G6: sign(33), G7: sign(33), G12: sign(33), G13: sign(33),
    G16: sign(33), G17: sign(33), G18: sign(33), G11: sign(28), G14: sign(28), G15: sign(28)
  }) : ({
    G7: row(38, 30),
    G4: hardware, G5: hardware, G16: hardware, G17: hardware, G18: hardware,
    G6: controls, G13: controls, G12: controls,
    G11: row(33, 17), G15: row(33, 17), G14: row(40, 18)
  })
}
