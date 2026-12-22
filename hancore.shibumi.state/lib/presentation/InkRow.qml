import QtQuick

// Only use for passive contents whose input surface lives outside the Row.
// A nonnegative gap measures a single icon/value pair from its ink. Trim
// bearings before Row lays out its children; never feed snapped positions back.
Row {
  id: root

  property bool optical: true
  property real inkGap: -1
  readonly property bool trim: inkGap >= 0
  readonly property real firstLeft: !first ? 0 : first.inkLeft !== undefined
    ? first.inkLeft : first.font !== undefined ? firstInk.tightBoundingRect.x / metricScale : 0
  readonly property real lastRight: {
    if (!last) return 0
    if (last.inkRight !== undefined) return last.inkRight
    if (last.font === undefined) return last.width
    const bounds = lastInk.tightBoundingRect
    const end = (bounds.x + bounds.width) / metricScale
    if (!boundLastAdvance) return end
    const limit = Math.min(last.width, end)
    return trim ? limit : Math.floor(limit)
  }
  leftPadding: trim ? -firstLeft : 0
  rightPadding: trim && last ? lastRight - last.width : 0
  Binding on spacing {
    when: root.trim && root.contents.length === 2
    value: root.inkGap - (root.first && root.first.inkRight !== undefined
      ? root.first.width - root.first.inkRight : 0)
      - (!root.last ? 0 : root.last.inkLeft !== undefined ? root.last.inkLeft
        : root.last.font !== undefined ? lastInk.tightBoundingRect.x / root.metricScale : 0)
  }
  property bool boundLastAdvance: false
  property real opticalBias: anchors.horizontalCenterOffset
  readonly property var contents: Array.from(children).filter(item => item.visible)
  readonly property int metricScale: 64
  // Keep the bearings of a digit slot stable without changing the painted value.
  property bool digitSlots: trim
  function metricText(item) {
    const text = item && item.text !== undefined ? item.text : ""
    return digitSlots ? text.replace(/\d/g, "0") : text
  }
  function metricFont(item) {
    if (!item || item.font === undefined) return Qt.font({pixelSize: 1})
    const font = item.font
    return Qt.font({family: font.family, pixelSize: font.pixelSize * metricScale,
      weight: font.weight, italic: font.italic, capitalization: font.capitalization,
      letterSpacing: font.letterSpacing * metricScale,
      wordSpacing: font.wordSpacing * metricScale,
      hintingPreference: Font.PreferNoHinting})
  }
  readonly property var first: contents.length ? contents[0] : null
  readonly property var last: contents.length ? contents[contents.length - 1] : null
  readonly property real inkLeft: first ? first.x + firstLeft : 0
  readonly property real inkRight: last ? last.x + lastRight : width
  readonly property real inkOffsetX: trim ? -opticalBias : optical
    ? (width - inkLeft - inkRight) / 2 - opticalBias : 0

  TextMetrics {
    id: firstInk
    text: root.metricText(root.first)
    font: root.metricFont(root.first)
  }
  TextMetrics {
    id: lastInk
    text: root.metricText(root.last)
    font: root.metricFont(root.last)
  }
  transform: Translate {
    x: root.inkOffsetX
  }
}
