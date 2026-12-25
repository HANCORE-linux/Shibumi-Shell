pragma ComponentBehavior: Bound

import QtQuick
import "BarSymbols.js" as Symbols

LightCell {
  id: sign
  required property var provider
  property string glyph: String.fromCodePoint(provider.lightTag()[0])
  function connectionIcon(kind, strength) { return Symbols.connectionIcon(kind, strength) }
  function batteryIcon(level, charging, full) { return Symbols.verticalBatteryIcon(level, charging, full) }
  property real number: NaN
  property bool faint: false
  property bool critical: false
  readonly property var colors: m?.palette
  readonly property color ink: critical ? colors.warning : open || hovered ? colors.accent : faint ? colors.track : colors.ink
  m: provider.sign?.m ?? provider.light
  open: !!provider.opened
  implicitWidth: m?.palette.bw ?? 0
  implicitHeight: provider?.sign?.lightRow.height ?? 0
  Loader {
    active: !!sign.m?.paper
    anchors.fill: parent
    sourceComponent: LightText {
      printed: true; text: sign.glyph
      centerY: sign.height/2 - (sign.critical ? 5 * sign.m.factor : 0)
      pixels: (sign.critical ? 15 : 17) * sign.m.zoom; limit: 22
      font.family: sign.colors.fontFamily; font.weight: Font.Normal
      color: sign.ink
    }
  }
  Loader {
    active: !!sign.m?.paper && sign.critical
    anchors.fill: parent
    sourceComponent: LightText {
      printed: true; text: String(Math.round(sign.number))
      centerY: sign.height/2 + 8.5 * sign.m.factor
      pixels: 9.5 * sign.m.zoom; limit: 27
      font.family: sign.colors.fontFamily
      color: sign.ink
    }
  }
}
