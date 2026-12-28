pragma ComponentBehavior: Bound

import QtQuick
import "BarSymbols.js" as Symbols

LightCell {
  id: sign
  required property var provider
  property string glyph: String.fromCodePoint(provider.lightTag()[0])
  function connectionIcon(kind, strength) { return Symbols.connectionIcon(kind, strength) }
  property real optical: 1
  property bool faint: false
  property bool critical: false
  readonly property var colors: m?.palette
  readonly property color ink: critical ? colors.warning : open || hovered ? dye?.hot ?? colors.accent
    : faint ? dye?.track ?? colors.track : dye?.sign ?? colors.signInk
  m: provider.sign?.m ?? provider.light
  open: !!provider.opened
  implicitWidth: m?.palette.bw ?? 0
  implicitHeight: provider?.sign?.lightRow.height ?? 0
  Loader {
    active: !!sign.m?.paper
    anchors.fill: parent
    sourceComponent: LightText {
      printed: true; text: sign.glyph
      centerY: sign.height/2
      pixels: 17 * sign.optical * sign.m.zoom; limit: 22
      font.family: sign.colors.fontFamily; font.weight: Font.Normal
      color: sign.ink
    }
  }
}
