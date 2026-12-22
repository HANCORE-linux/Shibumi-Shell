import QtQuick
import QtQuick.Window
import qs.Commons as Commons

// Paint after the liquid on its canvas and clock, even at zero charge.
WaterRing {
  required property bool charging
  continuousInterval: charging ? 48 : 0
  readonly property bool plasmaAnimating: charging && animating
  onChargingChanged: repaint()
  readonly property real physicalPixel: 1 / Math.max(1, Screen.devicePixelRatio)
  readonly property color lightAccent: Qt.tint(accent, Qt.rgba(foreground.r, foreground.g, foreground.b, 0.55))
  readonly property color brightInk: Qt.lighter(foreground, 1.12)
  property int arcFrame: 0
  width: Commons.Style.space(92)
  onWaveFrameChanged: if (charging) arcFrame = (arcFrame + 1) % 1440

  onPaint: {
    if (!panelOpen || !charging) return
    const ctx = getContext("2d"), center = width / 2, r = center - 4.5
    const t = arcFrame * Math.PI / 720, glow = lightAccent, ink = brightInk
    ctx.save()
    ctx.lineJoin = "round"; ctx.lineCap = "round"
    for (let i = 0; i < 5; i++) {
      const seed = i * 2.4, angle = i * Math.PI * 0.4 + t + 0.07 * Math.sin(3 * t + seed)
      const dx = Math.cos(angle), dy = Math.sin(angle), flicker = 0.85 + 0.15 * Math.sin(15 * t + seed)
      const bend = 4 * Math.sin(6 * t + seed)
      ctx.beginPath(); ctx.moveTo(center, center)
      // Ease into the kinks so adjacent bolts stay separated at the core.
      // Integer harmonics keep every point continuous across the wrap.
      for (let j = 1; j <= 16; j++) {
        const u = j / 16, d = r * u
        const kink = 1.3 * Math.sin(seed + j * j * 1.7 + (9 + j % 5) * t)
        const offset = j === 16 ? 0 : Math.min(1, 4 * u * u) * (bend * 4 * u * (1 - u) + kink)
        ctx.lineTo(center + dx * d - dy * offset, center + dy * d + dx * offset)
      }
      ctx.strokeStyle = Qt.rgba(glow.r, glow.g, glow.b, 0.16 * flicker)
      ctx.lineWidth = 2; ctx.stroke()
      ctx.strokeStyle = Qt.rgba(ink.r, ink.g, ink.b, 0.42 * flicker)
      ctx.lineWidth = physicalPixel; ctx.stroke()
    }
    ctx.beginPath(); ctx.arc(center, center, r * (0.155 + 0.005 * Math.sin(18 * t)), 0, Math.PI * 2)
    ctx.fillStyle = Qt.rgba(glow.r, glow.g, glow.b, 0.35); ctx.fill()
    ctx.beginPath(); ctx.arc(center, center, r * 0.054, 0, Math.PI * 2)
    ctx.fillStyle = Qt.rgba(ink.r, ink.g, ink.b, 0.85); ctx.fill()
    ctx.restore()
  }
}
