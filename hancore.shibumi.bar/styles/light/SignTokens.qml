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
  readonly property real low: hot ? palette.fade : 1
  readonly property int start: 32
  readonly property int startSize: 16
  readonly property int logo: 24
  readonly property int wsY: 66
  readonly property int gap: 11
  readonly property int longActive: 30
  readonly property int active: mini ? 22 : longActive
  readonly property int occupied: 9
  readonly property int dot: 5
  readonly property real grow: 1.6
  readonly property int longUpdateGap: 26
  readonly property int longBellGap: 22
  readonly property int updateGap: mini ? 18 : longUpdateGap
  readonly property int bellGap: mini ? 17 : longBellGap
  readonly property int trayGap: 22
  readonly property int update: 7
  readonly property int updateWidth: 4
  readonly property real flare: 9
  readonly property real flareWidth: 1.2
  readonly property real trayRadius: 4.5
  readonly property real small: 2.8
  readonly property int pitch: 26
  readonly property int longClock: 104
  readonly property int clock: mini ? 66 : longClock
  readonly property int radius: 17
  readonly property real stroke: 3.4
  readonly property real digits: 15.5
  readonly property real date: 8.5
  readonly property var baselines: mini ? [23.5, 42.5] : [29.5, 48.5, 67.5, 78.5]
  readonly property int weather: 22
  readonly property real sky: 3.2
  readonly property real boltPen: 2.4
  readonly property vector4d bolt: Qt.vector4d(1.5, -6, -3.5, 0)
  readonly property real sun: 5.5
  readonly property real rainX: 2.5
  readonly property real rainY: 6
  readonly property int cloud: 8
  readonly property int mist: 5
  readonly property int mediaGap: 30
  readonly property int media: 13
  readonly property real symbol: 2.2
  readonly property real pauseX: 2.6
  readonly property real pauseY: 3.2
  readonly property vector4d play: Qt.vector4d(-1.9, -3.4, 3.3, 0)
  readonly property int longQuickGap: 34
  readonly property int quickGap: mini ? 26 : longQuickGap
  readonly property int spacing: 7
  // Hit extents, independent of the ink. Adjacent cells share one boundary.
  readonly property int startAbove: 18
  readonly property int startBelow: 20
  readonly property int wsAbove: 10
  readonly property int updateAbove: mini ? 9 : statusBelow
  readonly property int statusBelow: 12
  readonly property int clockPad: 4
  readonly property int weatherAbove: 17
  readonly property int mediaAbove: 22
  readonly property int longMediaBelow: 19
  readonly property int mediaBelow: mini ? 16 : longMediaBelow
  readonly property int quickBelow: 13

  readonly property int foot: 12
  readonly property int segments: 8
  readonly property real sweep: 0.4 / (2 * Math.PI)
  readonly property real controlPen: 5.5
  readonly property real radioPen: 3.6
  readonly property int chargePen: 6
  readonly property int plugGap: 15
  readonly property int profilePitch: 9
  readonly property int point: 4
  readonly property real inner: 7.5
  readonly property int outer: 14
  readonly property int stem: 8
  readonly property vector4d slash: Qt.vector4d(-6, 7, 6, -7)

  // Divide each Y gap once between adjoining hit cells. In compact mode
  // only gaps compress further; the foot and mains dot stay fixed.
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
  function row(before, length, after, shortLength = length, pitch = 0, fixed = 0) {
    const scale = mini ? compactGapScale : 1, span = mini ? shortLength : length
    const height = span + (before + after) * scale + fixed
    return { pitch, span, height, gaps: before + after, compactInk: shortLength + fixed,
      dy: before * scale + (span - height) / 2,
      normal: before + length + after + fixed }
  }
  readonly property var hardware: row(15, 36, 14, 26, 7.6)
  readonly property var controls: row(14, 46, 8.5, 32, 15)
  readonly property var rows: ({
    G7: row(6, media * 2, 6),
    G4: hardware, G5: hardware, G16: hardware, G17: hardware, G18: hardware,
    G6: controls, G13: controls,
    G11: row(15.5, outer, 8.5), G15: row(10.5, 14, 7.5),
    G14: row(12.5, 0, 11.5), G12: row(9.5, 64, 0, 40, 0, plugGap + foot)
  })
}
