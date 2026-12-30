import QtQuick
import Quickshell.Io

Image {
  required property color ink
  required property color paper
  property url alternate
  readonly property url artwork: Qt.resolvedUrl("assets/shibumi-icon-hikiryo.svg")
  // Keep the original SVG on dark surfaces and its orange stroke on both.
  FileView {
    id: svg
    path: decodeURIComponent(String(artwork).slice(7))
    preload: false
    blockLoading: true
  }
  source: alternate.toString() ? alternate : paper.hslLightness > ink.hslLightness
    ? 'data:image/svg+xml;base64,' + Qt.btoa(svg.text().replace(/#d9d9db/g, String(Qt.rgba(ink.r, ink.g, ink.b, 1))))
    : artwork
  fillMode: Image.PreserveAspectFit
  smooth: true
  mipmap: true
}
