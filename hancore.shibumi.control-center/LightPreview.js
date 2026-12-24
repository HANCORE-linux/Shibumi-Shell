.pragma library

// One miniature for the Quick stage and the Bars card. Keep the strokes
// facing the same way when the plate moves to the other edge.
function draw(c, width, height, fg, accent, right, stage, paper) {
  const h = height - 4, k = h / 100
  const w = Math.min(h * 1.6, stage ? width * 0.56 : width - 2)
  const x = width * (stage ? 0.58 : 0.5) - w / 2, y = 2
  const ink = a => Qt.rgba(fg.r, fg.g, fg.b, a)
  function box(px, py, pw, ph, r, fill, line) {
    c.beginPath(); c.roundedRect(px, py, pw, ph, r * k, r * k)
    c.fillStyle = ink(fill); c.fill()
    c.strokeStyle = ink(line); c.lineWidth = 1; c.stroke()
  }
  function stroke(x1, y1, x2, y2, weight, color) {
    c.beginPath(); c.moveTo(x1, y1); c.lineTo(x2, y2)
    c.strokeStyle = color; c.lineWidth = weight * k; c.stroke()
  }
  box(x, y, w, h, 4, 0.05, 0.30)
  const bw = 15 * k, bx = right ? x + w - bw - 0.5 : x + 0.5
  const cx = bx + bw / 2 + (right ? -0.5 : 0.5)
  if (paper) {
    stroke(cx, y, cx, y + h - 6 * k, 1, accent)
    for (const [a,b] of [[2,25],[31,8],[44,12],[62,36]])
      box(cx - 5*k, y + a*k, 10*k, b*k, 1, 0.45, 0.6)
  } else box(bx, y + 0.5, bw, h - 1, 3.5, 0.17, 0.34)
  c.lineCap = "round"
  stroke(cx, y + 7 * k, cx, y + 13.5 * k, 2.1, accent)
  for (let i = 1; i < 4; i++)
    stroke(cx, y + (9.5 + i * 8.5) * k, cx, y + (12 + i * 8.5) * k, 2.1, ink(0.55))
  c.beginPath(); c.arc(cx, y + h / 2, 4.6 * k, 0, Math.PI * 2)
  c.strokeStyle = ink(0.28); c.lineWidth = 1.2 * k; c.stroke()
  c.beginPath(); c.arc(cx, y + h / 2, 4.6 * k, -Math.PI / 2, Math.PI * 0.95)
  c.strokeStyle = ink(0.8); c.stroke()
  const levels = [0.75, 0.35, 0.55, 0.9, 0.45, 0.65]
  levels.forEach((v, i) => {
    const row = y + h - (9 + i * 5) * k
    stroke(cx - 4 * k, row, cx + 4 * k, row, 1.5, ink(0.17))
    stroke(cx - 4 * k, row, cx + (8 * v - 4) * k, row, 1.5, ink(0.72))
  })
  const wx = x + (right ? 7 : 22) * k, wy = y + 7 * k, ww = w - 29 * k, wh = h - 14 * k
  box(wx, wy, ww * 0.56, wh, 2.5, 0.05, 0.20)
  box(wx + ww * 0.56 + 4 * k, wy, ww * 0.44 - 4 * k, wh, 2.5, 0.05, 0.20)
}
