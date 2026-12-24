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
    const mark = fg.hslLightness > .5 ? '#23322e' : '#f2eee3'
    for (const [a,b] of [[3,25],[32,11],[48,15],[68,29]]) {
      box(cx - 5.5*k, y + a*k, 11*k, b*k, 1, .95, .6)
      stroke(cx, y + (a-1)*k, cx, y + (a+2)*k, 1.3, accent)
      for (let j = 6; j < b-1; j += 5)
        stroke(cx-3*k, y + (a+j)*k, cx+3*k, y + (a+j)*k, 1.2, a === 3 && j === 6 ? accent : mark)
    }
  } else box(bx, y + 0.5, bw, h - 1, 3.5, 0.17, 0.34)
  c.lineCap = "round"
  function arc(row, r, a = 0, b = 2, alpha = .8) {
    c.beginPath(); c.arc(cx, y + row*k, r*k, a*Math.PI, b*Math.PI)
    c.strokeStyle = ink(alpha); c.lineWidth = 1.2*k; c.stroke()
  }
  function ribs(row) {
    for (const i of [-1,0,1]) stroke(cx+i*k,y+(row-1)*k,cx+i*3*k,y+(row-4+Math.abs(i))*k,1.3,ink(.75))
    arc(row+.5,.25)
  }
  if (!paper) {
    stroke(cx, y + 7 * k, cx, y + 13.5 * k, 2.1, accent)
    for (let i = 1; i < 3; i++)
      stroke(cx, y + (11 + i * 6) * k, cx, y + (13 + i * 6) * k, 2.1, ink(.55))
    arc(32,2.4); ribs(60); arc(69,3.3,0,2,.28); arc(69,3.3,-.5,.95)
    arc(81,4.2,-.92,-.08,.65); ribs(81)
    for (const i of [-1,0,1]) {
      const x0 = cx + i*3.4*k
      stroke(x0,y+86*k,x0,y+95*k,1.6,ink(.2))
      stroke(x0,y+(87+Math.abs(i)*3)*k,x0,y+95*k,1.6,ink(.85))
    }
    arc(48,4.6,0,2,.28); arc(48,4.6,-.5,.95)
  }
  const wx = x + (right ? 7 : 22) * k, wy = y + 7 * k, ww = w - 29 * k, wh = h - 14 * k
  box(wx, wy, ww * 0.56, wh, 2.5, 0.05, 0.20)
  box(wx + ww * 0.56 + 4 * k, wy, ww * 0.44 - 4 * k, wh, 2.5, 0.05, 0.20)
}
