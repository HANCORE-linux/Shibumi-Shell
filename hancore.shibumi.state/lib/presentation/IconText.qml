import QtQuick

Text {
  id: root

  property real fill: 0
  property int inkAlignment: 0
  property bool barText: false
  property bool wholeInk: false
  property bool hintedInk: false
  // A smaller inline label can follow its larger sibling without changing
  // its own font, advance or input reservation.
  property font baselineFont: root.font
  property alias inkAxisItem: placement.axisItem
  renderType: Text.QtRendering
  font.family: "Material Symbols Rounded"
  font.variableAxes: root.barText ? ({}) : ({ "FILL": root.fill })

  BarInk { id: placement; target: root }
  readonly property var outline: !barText ? null : placement.measure(
    baselineFont.family, baselineFont.pixelSize * placement.metricScale,
    baselineFont.weight, baselineFont.italic, wholeInk ? text : placement.caption())
  readonly property real outlineWidth: outline ? outline.bounds.width / placement.metricScale : implicitWidth
  readonly property bool rasterInk: wholeInk && hintedInk && renderType === Text.NativeRendering
    && !!outline && !outline.raised
  readonly property real inkBaseline: {
    if (!outline) return 0
    if (!rasterInk) return placement.baselineFor(outline.bounds)
    const size = Math.max(1, Math.round(font.pixelSize * placement.dpr))
    const raster = placement.measure(font.family, size, font.weight, font.italic,
      text, font.hintingPreference)
    return placement.baselineFor(raster.bounds, placement.dpr)
  }
  transform: Translate {
    x: {
      if (!root.outline || !placement.enabled) return 0
      if (!root.inkAlignment) return placement.snapX(0)
      const bounds = root.outline.bounds
      if (root.inkAlignment === Text.AlignHCenter)
        return placement.snapX(root.width / 2 - (bounds.x + bounds.width / 2) / placement.metricScale)
      const right = root.inkAlignment === Text.AlignRight
      return placement.snapX((right ? root.width : 0)
        - (bounds.x + (right ? bounds.width : 0)) / placement.metricScale)
    }
    y: root.barText && placement.enabled
      ? root.renderType === Text.NativeRendering
        ? placement.textTop(root.inkBaseline, root.baselineOffset)
        : root.inkBaseline - root.baselineOffset
      : 0
  }
}
