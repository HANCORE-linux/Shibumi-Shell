import QtQuick
import qs.Commons as Commons
import "../shibumi" as Shared

Shared.VisualTokens {
  readonly property bool dark: paper.hslLightness < ink.hslLightness
  readonly property bool mono: Commons.Color.accent.hsvSaturation < 0.12
  readonly property color plate: dark ? mix(paper, Qt.rgba(0, 0, 0, 1), 0.45) : Commons.Util.alpha(paper, 1)
  readonly property color body: mono ? mix(paper, ink, dark ? 0.58 : 0.5) : ink
  readonly property color core: !dark ? body : mono ? mix(paper, ink, 0.62)
    : mix(ink, Qt.rgba(1, 1, 1, 1), 0.45)
  readonly property color accent: mono ? ink : Commons.Color.accent
  readonly property color dim: mix(sumi, ink, dark ? 0.4 : 0.35)
  readonly property color warning: Commons.Color.urgent
  readonly property color track: dark ? Commons.Util.alpha(mix(sumi, ink, 0.35), 0.26)
    : Commons.Util.alpha(ink, 0.15)
  readonly property color shade: dark ? Qt.rgba(0, 0, 0, 0.45)
    : Qt.rgba(ink.r * 0.6, ink.g * 0.6, ink.b * 0.6, 0.28)
}
