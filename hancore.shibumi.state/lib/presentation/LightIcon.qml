import QtQuick

// A single cached texture, including the halo. Coordinates are logical pixels
// from the optical centre; only the ink changes, not the surrounding hit box.
Canvas {
  required property var cell
  required property string kind
  property real dy: 0
  property real level: 1
  property real zoom: 1
  property real pen: 2.1
  property string detail: ''
  property bool hot: cell.open || cell.hovered
  property bool inverse: false
  readonly property var p: cell.m?.palette ?? cell.p
  readonly property var colors: [p.core, p.dim, p.track, p.hot, p.glow, p.halo, p.warning, p.accent, p.plate, p.ink, p.strips]
  property var pieces: []
  readonly property var drawing: [kind, level, detail, hot, zoom, pen, colors, pieces, inverse]
  onDrawingChanged: if (visible) requestPaint()
  onVisibleChanged: if (visible) requestPaint()
  visible: !cell.m.paper || kind === 'quick'
  width: 96; height: 96; scale: .5
  x: (parent.width - width) / 2
  y: (parent.height - height) / 2 + dy
  opacity: cell.m.fits(this, height / 2 - 11, height / 2 + 11) ? 1 : 0
  onPaint: {
    if (!visible) return
    draw(getContext('2d'), false)
  }
  function paperQuick(c, color) {
    c.beginPath(); c.path = 'M0,-7V1.5M-3,2.6L-7.6,-2.6M3,2.6L7.6,-2.6'
    c.lineWidth = 1.7; c.strokeStyle = color; c.stroke()
    c.beginPath(); c.arc(0,6,1.3,0,2*Math.PI); c.fillStyle = color; c.fill()
  }
  function draw(c, tag) {
    const pi = Math.PI
    c.reset(); c.translate(c.canvas.width / 2, c.canvas.height / 2); c.scale(2, 2)
    c.lineJoin = c.lineCap = 'round'
    let alpha = 1
    // 0 track, .5 dim, .7 idle radio, 1 ink. Never add signal on hover.
    function stroke(weight, value = level, active = hot && value > 0, warn = false) {
      const color = tag ? (value ? p.accent : p.track) : inverse ? p.plate : warn ? p.warning : active ? (p.strips ? p.accent : p.hot)
        : value <= 0 ? p.track : value === .5 ? p.dim : p.core
      const glow = warn ? p.warning : active ? p.halo : p.glow
      const light = tag || inverse || p.strips ? 0 : warn || active || value > .5 ? 1 : 0
      // Approximate the halo inside the cached draw. Canvas shadowBlur
      // convolves a scratch image for every rib, even on a one-pixel change.
      if (glow.a && light) {
        c.strokeStyle = glow
        const spread = light * (active ? 2 : 1) / zoom
        for (let i = 1; i <= 6; ++i) {
          c.globalAlpha = alpha * light * (7 - i) * .013
          c.lineWidth = weight + spread * i * 1.8
          c.stroke()
        }
      }
      c.globalAlpha = alpha * (!active && value === .7 ? .7 : 1)
      c.lineWidth = weight; c.strokeStyle = color; c.stroke(); c.globalAlpha = 1
    }
    function path(d, w = pen, z = zoom) {
      c.save(); c.scale(z, z); c.beginPath(); c.path = d; stroke(w / z); c.restore()
    }
    function arc(x, y, r, a, b, weight, v) {
      c.beginPath(); c.arc(x, y, r, a, b); stroke(weight, v)
    }
    switch (kind) {
    case 'quick':
      if (p.strips) return paperQuick(c, tag || hot ? p.accent : p.ink)
      c.translate(0,9)
      for (const i of [-1,0,1]) {
        c.save(); c.rotate(i * .8)
        c.beginPath(); c.moveTo(0,-7.4); c.lineTo(0,-18.6)
        stroke(3.8, i === -1 && level ? 1 : .5); c.restore()
      }
      arc(0,0,1.15,0,2*pi,2.3,.5)
      break
    case 'cup': path('M-6,-3.4H4V2.6C4,7 -6,7 -6,2.6ZM4.2,-2.2C8.4,-2.4 8.4,3 4,2.8M-3.2,-8V-5.8M1.2,-8V-5.8'); break
    case 'shot': path('M-7.2,-3V-6H-4M4,-6H7.2V-3M7.2,3V6H4M-4,6H-7.2V3M0,-2.6A2.6,2.6 0 1 1 -.01,-2.6'); break
    case 'film': path('M-7,-5H7V5H-7ZM-2,-2.4L2.6,0L-2,2.4Z'); break
    case 'brush': path('M6.8,-7L-.6,.6M-1.6,1.4C-4.6,.6 -5.2,3.4 -7.2,6.4C-3,7.8 1.4,6 .8,3'); break
    case 'pic': path('M-7,-5.6H7V5.6H-7ZM-6.4,4.4L-2,-1L.8,2.4L2.8,.4L6.4,4.4'); break
    case 'lines':
      pieces.forEach(([key, v, mute, low, charging, selected, fade], i) => {
        c.save(); c.translate((i - (pieces.length - 1) / 2) * 13.4, 0)
        alpha = selected ? 1 : fade
        c.beginPath(); c.moveTo(0,16); c.lineTo(0,-34); stroke(4.6,0)
        if (v > 0) {
          if (mute) alpha *= .25
          c.beginPath(); c.moveTo(0,16); c.lineTo(0,16 - 50 * Math.min(v,1))
          stroke(4.6,1,selected,low)
        }
        alpha = selected ? 1 : fade
        c.translate(0,28)
        const z = key === 'G6' ? .58 : key === 'G13' ? .68 : .6
        c.scale(z,z); c.beginPath()
        if (key === 'G6') c.path = 'M-7.4,-2.4H-4.2L-.4,-6V6L-4.2,2.4H-7.4Z' + (mute ? 'M3,-2L7,2M3,2L7,-2' : 'M2.8,-2.8A4,4 0 0 1 2.8,2.8M5.2,-5.2A7.4,7.4 0 0 1 5.2,5.2')
        else if (key === 'G13') c.path = 'M0,-3A3,3 0 1 1 -.01,-3M0,-5.4V-7.4M3.8,-3.8L5.2,-5.2M5.4,0H7.4M3.8,3.8L5.2,5.2M0,5.4V7.4M-3.8,3.8L-5.2,5.2M-5.4,0H-7.4M-3.8,-3.8L-5.2,-5.2'
        else c.path = charging ? 'M1.6,-6.6L-3.4,1H.4L-1.6,6.6L3.6,-1.2H-.2Z' : 'M-3.6,7V-5.4H3.6V7ZM-1.4,-7.6H1.4'
        stroke(1.5/z, mute ? .5 : 1, selected, low)
        c.restore()
      })
      break
    case 'box': path('M0,-7.4L6.6,-3.7L6.6,3.7L0,7.4L-6.6,3.7L-6.6,-3.7ZM-6.4,-3.6L0,0L6.4,-3.6M0,.4L0,7.2'); break
    case 'bell':
      path('M-6.4,4.4L6.4,4.4M-4.7,4.2C-4.7,-1 -5.2,-6.6 0,-6.6C5.2,-6.6 4.7,-1 4.7,4.2M-1.7,7C-.8,7.9 .8,7.9 1.7,7')
      if (detail === 'dnd') path('M-7,-6L7,7')
      break
    case 'apps': path('M-6.4,-6.4H-1.5V-1.5H-6.4ZM1.5,-6.4H6.4V-1.5H1.5ZM-6.4,1.5H-1.5V6.4H-6.4ZM1.5,1.5H6.4V6.4H1.5Z'); break
    case 'wifi':
      arc(0,6.6,12.6,-pi*.755,-pi*.245,pen,level >= 3 ? 1 : 0)
      arc(0,6.6,7.2,-pi*.755,-pi*.245,pen,level >= 2 ? 1 : 0)
      arc(0,5.5,.9,0,2*pi,1.8,level > 0 ? 1 : 0)
      break
    case 'wired': path('M-5,-7H5V0H-5ZM0,0V5M-8,5H8M-8,3V7M8,3V7'); break
    case 'bt': path('M-4.3,-3.9L4.3,3.9L0,7.4L0,-7.4L4.3,-3.9L-4.3,3.9'); break
    case 'gauge':
      c.translate(0,1.2); path('M-6.1,5.5A8.2,8.2 0 1 1 6.1,5.5')
      if (level) path(detail === 'power-saver' ? 'M.5,1.1L-3.5,-3.5' : detail === 'performance' ? 'M-.5,1.1L3.5,-3.5' : 'M0,1.1V-5')
      break
    case 'day': path('M0,-3.7A3.7,3.7 0 1 1 -.01,-3.7M0,-6V-8.4M4.3,-4.3L5.9,-5.9M6,0H8.4M4.3,4.3L5.9,5.9M0,6V8.4M-4.3,4.3L-5.9,5.9M-6,0H-8.4M-4.3,-4.3L-5.9,-5.9'); break
    case 'night': path('M2.2,-7A7.2,7.2 0 1 0 6.8,2.6A6,6 0 0 1 2.2,-7Z'); break
    case 'fog': path('M-4.4,.6C-8.8,.6 -8.4,-4.4 -4.8,-4.4C-4.8,-9.2 2.4,-9.4 3.6,-5.2C8.2,-5.6 8.4,.6 4.2,.6ZM-6.4,4H6.4M-3.6,7.4H3.6'); break
    case 'rain': case 'snow': case 'bolt':
      path('M-4.4,1.6C-8.8,1.6 -8.4,-3.8 -4.8,-3.8C-4.8,-8.8 2.4,-9 3.6,-4.7C8.2,-5.2 8.4,1.6 4.2,1.6' + (kind === 'bolt' ? 'M1.6,-.4L-2,4.6H1.2L-1,8.6'
        : kind === 'rain' ? 'ZM-3.4,4.4L-4.8,8M.8,4.4L-.6,8M5,4.4L3.6,8'
        : 'ZM-3.6,4.2V8M-5.4,5.1L-1.8,7.1M-5.4,7.1L-1.8,5.1M3.6,4.2V8M1.8,5.1L5.4,7.1M1.8,7.1L5.4,5.1'))
      break
    default: path('M-4.6,4.8C-9.4,4.8 -9,-1.2 -5,-1.2C-5,-6.8 2.6,-7.2 3.8,-2.2C8.8,-2.8 9,4.8 4.6,4.8Z')
    }
  }
}
