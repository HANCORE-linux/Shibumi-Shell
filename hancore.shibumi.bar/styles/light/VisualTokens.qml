import QtQuick
import qs.Commons as Commons
import "../shibumi" as Shared

Shared.VisualTokens {
  readonly property int bw: 46
  readonly property real blur: 5
  readonly property real bloom: 11
  readonly property real warningBlur: 9
  readonly property color glow: Commons.Util.alpha(ink, !dark ? 0 : mono ? 0.18 : 0.55)
  readonly property color halo: Commons.Util.alpha(accent, dark ? 1 : mono ? 0.45 : 0.8)
  readonly property color hot: mono ? ink : mix(accent, Qt.rgba(1,1,1,1), dark ? 0.74 : 0.08)
  readonly property color warningCore: dark ? mix(warning, Qt.rgba(1,1,1,1), 0.25) : warning

  function signFor(item) {
    for (let p = item.parent; p; p = p.parent)
      if (p.lightRow) return p
    return null
  }
  function lightFor(item) {
    for (let p = item.parent; p; p = p.parent)
      if (p.signTokens) return p.signTokens
    return null
  }
  readonly property bool dark: paper.hslLightness < ink.hslLightness
  readonly property bool mono: presentation.accent === "accent" && Commons.Color.accent.hsvSaturation < 0.12
  readonly property color plate: dark ? mix(paper, Qt.rgba(0, 0, 0, 1), 0.45) : Commons.Util.alpha(paper, 1)
  readonly property color body: mono ? mix(paper, ink, dark ? 0.58 : 0.5) : ink
  readonly property color core: !dark ? body : mono ? mix(paper, ink, 0.62)
    : mix(ink, Qt.rgba(1, 1, 1, 1), 0.45)
  readonly property color accent: presentation.accent === "accent" ? Commons.Color.accent
    : stateService?.selectedColor ?? Commons.Color.accent
  readonly property color plateFill: glassRequested ? Commons.Util.alpha(plate, glass ? 0.55 : 0.94) : plate
  readonly property color cardFill: glassRequested ? Commons.Util.alpha(plate, glass ? 0.75 : 0.94) : plate
  readonly property bool castShadow: shadowEnabled && !glass
  readonly property color dim: mix(sumi, ink, dark ? 0.4 : 0.35)
  readonly property color warning: Commons.Color.urgent
  readonly property color warningTrack: Commons.Util.alpha(warning, dark ? 0.28 : 0.24)
  readonly property color track: dark ? Commons.Util.alpha(mix(sumi, ink, 0.35), glass ? 0.48 : 0.26)
    : Commons.Util.alpha(ink, glass ? 0.29 : 0.15)
  readonly property color shade: dark ? Qt.rgba(0, 0, 0, 0.45)
    : Qt.rgba(ink.r * 0.6, ink.g * 0.6, ink.b * 0.6, 0.28)
}
