pragma ComponentBehavior: Bound

import QtQuick
import "BarSymbols.js" as Symbols

LightCell {
  id: sign
  required property var provider
  property string glyph: String.fromCodePoint(provider.lightTag()[0])
  function radioIcon(state) { return Symbols.glyph(state) }
  function connectionIcon(kind, strength) { return Symbols.connectionIcon(kind, strength) }
  function batteryIcon(level, charging, full) { return Symbols.verticalBatteryIcon(level, charging, full) }
  property real number: NaN
  property bool faint: false
  property bool critical: false
  property bool marked: false
  readonly property bool highlighted: open || hovered || marked
  readonly property bool unknown: !isNaN(number) && number < 0
  readonly property var colors: m?.palette
  readonly property color ink: highlighted ? colors.accent : critical ? colors.warning
    : faint || unknown ? colors.track : colors.ink
  m: provider.sign?.m ?? provider.light
  open: !!provider.opened
  implicitWidth: m?.palette.bw ?? 0
  implicitHeight: provider.sign?.lightRow.height ?? 0
  LightText {
    printed: true
    text: sign.glyph
    centerY: sign.height/2 - (isNaN(sign.number) ? 0 : 5.5 * sign.m.factor)
    pixels: 17 * sign.m.zoom; limit: 22
    font.family: sign.colors.fontFamily; font.weight: Font.Normal
    color: sign.ink
  }
  LightText {
    printed: true
    visible: !isNaN(sign.number)
    text: visible ? sign.unknown ? '–' : String(Math.round(sign.number)).padStart(2,'0') : ''
    centerY: sign.height/2 + 9 * sign.m.factor
    pixels: 9.5 * sign.m.zoom; limit: 27
    font.family: sign.colors.fontFamily
    color: sign.highlighted || sign.critical || sign.faint || sign.unknown ? sign.ink : sign.colors.dim
  }
}
