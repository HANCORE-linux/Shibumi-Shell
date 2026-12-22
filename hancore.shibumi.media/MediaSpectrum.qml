pragma ComponentBehavior: Bound

import QtQuick

Canvas {
  id: root

  property var levels: []
  property color tint: "white"
  property var themeColors: []

  // One spoke per band on each side, low frequencies at the top. Only
  // lengths and opacity change on the panel clock, never these directions.
  readonly property var spokes: Array.from({length: 24}, (_, i) => {
    const angle = (i + 0.5) * Math.PI / 24
    return { x: Math.sin(angle), y: -Math.cos(angle) }
  })

  onLevelsChanged: requestPaint()
  onTintChanged: requestPaint()
  onThemeColorsChanged: requestPaint()
  onWidthChanged: requestPaint()
  onHeightChanged: requestPaint()
  Component.onCompleted: requestPaint()

  onPaint: {
    const ctx = getContext("2d")
    ctx.clearRect(0, 0, width, height)
    ctx.save()
    ctx.translate(width / 2, height / 2)
    const unit = Math.min(width, height) / 120
    ctx.scale(unit, unit)
    ctx.lineWidth = 3
    ctx.lineCap = "round"
    const palette = themeColors || []
    if (palette.length > 1) {
      const gradient = ctx.createRadialGradient(0, 0, 41, 0, 0, 60)
      for (let i = 0; i < palette.length; i++)
        gradient.addColorStop(i / (palette.length - 1), palette[i])
      ctx.strokeStyle = gradient
    } else {
      ctx.strokeStyle = palette[0] || tint
    }
    const values = levels || []
    for (let i = 0; i < spokes.length; i++) {
      const level = Math.max(0, Math.min(1, Number(values[i]) || 0))
      const end = 45 + 13.5 * level // Leave the round cap inside the 60-unit radius.
      const {x, y} = spokes[i]
      ctx.globalAlpha = 0.55 + 0.45 * level
      ctx.beginPath()
      ctx.moveTo(43 * x, 43 * y)
      ctx.lineTo(end * x, end * y)
      ctx.moveTo(-43 * x, 43 * y)
      ctx.lineTo(-end * x, end * y)
      ctx.stroke()
    }
    ctx.restore()
  }
}
