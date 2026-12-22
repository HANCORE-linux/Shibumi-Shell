.pragma library
.import QtQuick 2.15 as Quick

// Pure measurement memo, shared by one QML engine. Keep only copied values,
// never a delegate, font engine, path or binding. FIFO bounds dynamic labels.
const boxes = new Map()

function measure(factory, family, size, weight, italic, text, hint) {
  const key = family.length + ':' + family + size + '/' + weight + '/' + italic + '/' + hint + '/' + text
  const hit = boxes.get(key)
  // Theme changes select a different key. Age out fallback measurements too:
  // retry on demand after a font install, without an idle invalidation timer.
  const now = Date.now()
  if (hit && Math.abs(now - hit.time) < 60000) return hit
  const item = factory.createObject(null, { text, nativeInk: hint !== undefined,
    font: Qt.font({family, pixelSize: size, weight, italic, hintingPreference: hint ?? Quick.Font.PreferNoHinting}) })
  const b = item.tightBoundingRect
  const raised = b.y + b.height === 0
  const height = raised && hint === undefined && text ? item.outline.height : b.height
  const result = { time: now, raised, bounds: Qt.rect(b.x, b.y, b.width, height) }
  item.destroy()
  if (text.length <= 256) {
    if (boxes.size >= 512) boxes.delete(boxes.keys().next().value)
    boxes.set(key, result)
  }
  return result
}
