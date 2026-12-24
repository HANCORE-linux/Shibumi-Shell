import QtQuick

Text {
  id: label
  required property real centerY
  required property real pixels
  required property real limit
  font.pixelSize: pixels * 2
  font.weight: Font.Medium
  textFormat: Text.PlainText
  renderType: Text.NativeRendering
  transformOrigin: Item.TopLeft
  scale: Math.min(0.5, limit / Math.max(1, bounds.width, bounds.height))
  TextMetrics { id: metrics; font: label.font; text: label.text }
  readonly property rect bounds: metrics.tightBoundingRect
  BarInk { id: grid; target: label }
  transform: Translate {
    x: grid.snapX(label.parent.width / 2 - (label.bounds.x + label.bounds.width / 2) * label.scale)
    y: grid.snapY(label.centerY - (label.bounds.y + label.bounds.height / 2) * label.scale)
      - label.baselineOffset * label.scale
  }
}
