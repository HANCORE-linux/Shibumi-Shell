import QtQuick
import "BarSymbols.js" as Symbols

Text {
  id: label
  function symbol(name) { return Symbols.glyph(name) }
  property bool printed: false
  required property real centerY
  required property real pixels
  required property real limit
  // Single ideographs need no layout tables. Keep shaping for icon fallback.
  readonly property bool ideograph: printed && /^[\u4e00-\u9fff]$/.test(text)
  font.preferShaping: !ideograph
  font.pixelSize: pixels * 2
  font.weight: Font.Medium
  textFormat: Text.PlainText
  renderType: Text.NativeRendering
  transformOrigin: Item.TopLeft
  scale: Math.min(0.5, limit / Math.max(1, bounds.width, bounds.height))
  TextMetrics { id: metrics; font: label.font; text: label.text }
  // Qt can extend a raised glyph's tight box down to the baseline.
  // Use the outline height in that case, before scaling to the sheet.
  readonly property rect box: metrics.tightBoundingRect
  readonly property bool raised: ideograph && box.y + box.height === 0
  readonly property rect bounds: raised
    ? grid.measure(font.family, font.pixelSize, font.weight, font.italic, text).bounds : box
  BarInk { id: grid; target: label; localGrid: label.printed }
  transform: Translate {
    x: grid.snapX(label.parent.width / 2 - (label.bounds.x + label.bounds.width / 2) * label.scale)
    readonly property real baseline: label.centerY - (label.bounds.y + label.bounds.height / 2) * label.scale
    y: (label.ideograph && !label.raised ? baseline : grid.snapY(baseline)) - label.baselineOffset * label.scale
  }
}
