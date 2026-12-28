import QtQuick

// Coordinates relative to the sign centre. A zero-length segment is a dot;
// a positive radius selects a ring.
ShaderEffect {
  required property var cell
  readonly property var m: cell.m
  readonly property var palette: m.palette
  visible: !m.paper
  property real dx: 0
  property real dy: 0
  property vector4d line: Qt.vector4d(0, 0, 0, 0)
  property real radius: 0
  property int softRing: 0
  property real pen: m.symbol
  property real lit: 1
  property bool track: false
  property bool warning: false
  property real heat: cell.heat
  property int corners: 0 // 1: closed play triangle
  property var dye: radius || warning ? null : cell.dye
  property color rail: !track ? 'transparent' : warning
    ? Qt.tint(palette.track, palette.warningTrack) : dye?.track ?? palette.track
  property color body: warning ? palette.warning : dye?.sign ?? palette.body
  property color core: warning ? palette.warningCore : dye?.sign ?? palette.core
  property color glow: warning ? palette.warning : palette.glow
  readonly property color accent: palette.accent
  property color hot: dye?.hot ?? palette.hot
  property color halo: palette.halo
  readonly property real blur: warning ? palette.warningBlur : palette.blur
  readonly property real bloom: palette.bloom
  readonly property size extent: Qt.size(width, height)
  width: 2 * (Math.max(radius, Math.abs(line.x), Math.abs(line.z)) + pen + 16)
  readonly property real halfInk: Math.max(radius, Math.abs(line.y), Math.abs(line.w)) + pen / 2
  height: 2 * (halfInk + pen / 2 + 16)
  opacity: m.fits(this, height / 2 - halfInk, height / 2 + halfInk) ? 1 : 0
  x: parent.width / 2 + dx - width / 2
  y: parent.height / 2 + dy - height / 2
  fragmentShader: Qt.resolvedUrl('light.frag.qsb')
}
