import QtQuick

// A single cached texture. Coordinates are logical pixels
// from the optical centre; only the ink changes, not the surrounding hit box.
Canvas {
  required property var cell
  required property string kind
  property real dy: 0
  property real level: 1
  property real zoom: 1
  property real pen: 1.55
  property string detail: ''
  property bool hot: cell.open || cell.hovered
  property bool inverse: false
  readonly property var p: cell.m?.palette ?? cell.p
  readonly property var colors: [p.core, p.dim, p.track, p.hot, p.warning, p.accent, p.plate, p.signInk, p.strips]
  readonly property var drawing: [kind, level, detail, hot, zoom, pen, colors, inverse, cell.dye]
  onDrawingChanged: if (visible) requestPaint()
  onVisibleChanged: if (visible) requestPaint()
  visible: !cell.m.paper || kind === 'quick' || kind === 'G6' || kind === 'G12'
  width: 48; height: 48; scale: .5
  x: (parent.width - width) / 2
  y: (parent.height - height) / 2 + dy
  opacity: cell.m.fits(this, height / 2 - 11, height / 2 + 11) ? 1 : 0
  onPaint: {
    if (!visible) return
    draw(getContext('2d'))
  }
  function fan(c, color) {
    const k = .64, h = .33, inner = 6.4*k, outer = 18*k
    const x = Math.sin(h), y = -Math.cos(h)
    c.translate(0,6); c.fillStyle = color
    for (let i = -1; i <= 1; ++i) {
      c.save(); c.rotate(i*.8); c.globalAlpha = i ? .55 : 1
      c.beginPath(); c.moveTo(-inner*x,inner*y); c.lineTo(-outer*x,outer*y)
      c.quadraticCurveTo(0,-21.2*k,outer*x,outer*y); c.lineTo(inner*x,inner*y)
      c.arc(0,0,inner,-Math.PI/2+h,-Math.PI/2-h,true); c.closePath(); c.fill(); c.restore()
    }
    c.beginPath(); c.arc(0,0,1.35,0,2*Math.PI); c.fill()
  }
  function paperBattery(c) {
    c.save(); c.scale(.8,.8); c.translate(-12,-12)
    c.beginPath(); c.roundedRect(6,4,12,18,1.3,1.3); c.fill()
    c.fillRect(9,2,6,2)
    c.globalCompositeOperation = 'destination-out'
    if (detail === 'charging' || detail === 'mains') {
      if (detail === 'charging') {
        c.fillRect(8,6,8,14)
        c.globalCompositeOperation = 'source-over'
      }
      c.beginPath(); c.path = 'M11.2,19.4V14.2H8.9L12.9,6.8V12H15.1Z'; c.fill()
    } else if (detail === 'low' && level <= .1) {
      c.fillRect(10.9,8,2.2,6.4); c.fillRect(10.9,16.2,2.2,2.2)
    } else if (level <= .97) c.fillRect(8,6,8,Math.min(12,14*(1-level)))
    c.restore()
  }
  function draw(c, tagColor) {
    const tag = !!tagColor, pi = Math.PI
    c.reset(); c.translate(c.canvas.width / 2, c.canvas.height / 2); c.scale(2, 2)
    c.lineJoin = c.lineCap = 'round'
    const dye = tag || inverse || kind === 'rec' || ['low','charging','mains'].includes(detail) ? null : cell.dye
    const ink = kind === 'rec' || (!tag && detail === 'low') ? p.warning : tag ? tagColor : inverse ? p.plate
      : dye ? (hot ? dye.hot : dye.sign) : hot ? (p.strips ? p.accent : p.hot)
      : p.strips && (kind === 'G6' || kind === 'G12') ? p.signInk : p.core
    const strength = ['G6','G12','G13','quick'].includes(kind) ? 1 : level
    function stroke(weight, value = strength) {
      const color = value <= 0 ? dye?.track ?? p.track : value === .5 && !hot && !tag ? dye?.dim ?? p.dim : ink
      c.globalAlpha = !hot && value === .7 ? .7 : 1
      c.lineWidth = weight; c.strokeStyle = color; c.stroke(); c.globalAlpha = 1
    }
    function path(d, w = pen, z = tag && (kind === 'box' || kind === 'bell' || kind === 'apps') ? 1 : zoom) {
      c.save(); c.scale(z, z); c.beginPath(); c.path = d; stroke(w / z); c.restore()
    }
    function arc(x, y, r, a, b, weight, v) {
      c.beginPath(); c.arc(x, y, r, a, b); stroke(weight, v)
    }
    switch (kind) {
    case 'quick':
      if (p.strips) return fan(c, dye ? ink : tag || hot ? p.accent : p.signInk)
      c.translate(0,4.7)
      for (const i of [-1,0,1]) {
        c.save(); c.rotate(i * .8)
        c.beginPath(); c.moveTo(0,-4.4); c.lineTo(0,-10.8)
        stroke(1.8); c.restore()
      }
      arc(0,0,.68,0,2*pi,1.35)
      break
    case 'cup': path('M-6,-3.4H4V2.6C4,7 -6,7 -6,2.6ZM4.2,-2.2C8.4,-2.4 8.4,3 4,2.8M-3.2,-8V-5.8M1.2,-8V-5.8'); break
    case 'rec':
      arc(0,0,6.4,0,2*pi,pen)
      c.beginPath(); c.arc(0,0,2.9,0,2*pi); c.fillStyle = ink; c.fill(); break
    case 'mic': path('M-2.4,-5A2.4,2.4 0 0 1 2.4,-5V-.6A2.4,2.4 0 0 1 -2.4,-.6ZM-5.3,-1.2A5.3,5.3 0 0 0 5.3,-1.2M0,4.2V7M-2.6,7H2.6'); break
    case 'shot': path('M-7.2,-3V-6H-4M4,-6H7.2V-3M7.2,3V6H4M-4,6H-7.2V3M0,-2.6A2.6,2.6 0 1 1 -.01,-2.6'); break
    case 'film': path('M-7,-5H7V5H-7ZM-2,-2.4L2.6,0L-2,2.4Z'); break
    case 'brush': path('M6.8,-7L-.6,.6M-1.6,1.4C-4.6,.6 -5.2,3.4 -7.2,6.4C-3,7.8 1.4,6 .8,3'); break
    case 'pic': path('M-7,-5.6H7V5.6H-7ZM-6.4,4.4L-2,-1L.8,2.4L2.8,.4L6.4,4.4'); break
    case 'chip': path('M-4.8,-4.8H4.8V4.8H-4.8ZM-2.2,-4.8V-7.4M2.2,-4.8V-7.4M-2.2,4.8V7.4M2.2,4.8V7.4M-4.8,-2.2H-7.4M-4.8,2.2H-7.4M4.8,-2.2H7.4M4.8,2.2H7.4',pen,.8); break
    case 'G6':
      path('M-7.2,-2.3H-4.2L-.8,-5.6V5.6L-4.2,2.3H-7.2Z')
      if (p.strips) { c.fillStyle = ink; c.fill() }
      if (detail === 'mute') path('M3,-2L7,2M3,2L7,-2')
      else for (let i=0; i<2; ++i) arc(1.2,0,3.2+3*i,-pi*.27,pi*.27,pen,level > i ? 1 : 0)
      break
    case 'G13':
      arc(0,0,3.1,0,2*pi,pen)
      for (let i=0; i<8; ++i) {
        c.save(); c.rotate(i*pi/4); c.beginPath(); c.moveTo(0,5.6); c.lineTo(0,7.3)
        stroke(pen,Math.min(i,8-i) < level ? 1 : 0); c.restore()
      }
      break
    case 'G12':
      c.fillStyle = ink
      if (p.strips) return paperBattery(c)
      if (detail === 'charging' || detail === 'mains') {
        path('M-1.2,-7.6H1.2')
        if (detail === 'mains') {
          c.beginPath(); c.roundedRect(-4.98,-5.98,9.96,13.96,3.2,3.2); c.fill()
          c.globalCompositeOperation = 'destination-out'
        } else path('M-1.7,-5.2A2.5,2.5 0 0 0 -4.2,-2.7V4.7A2.5,2.5 0 0 0 -2.8,6.95M2.8,-4.95A2.5,2.5 0 0 1 4.2,-2.7V4.7A2.5,2.5 0 0 1 1.7,7.2')
        c.beginPath(); c.path = 'M1.1,-3.4L-2.1,1.5H0L-.9,5.2L2.3,.3H.2Z'; c.fill(); stroke(detail === 'mains' ? 1 : .8)
        c.globalCompositeOperation = 'source-over'
      } else {
        path('M-1.7,-5.2H1.7A2.5,2.5 0 0 1 4.2,-2.7V4.7A2.5,2.5 0 0 1 1.7,7.2H-1.7A2.5,2.5 0 0 1 -4.2,4.7V-2.7A2.5,2.5 0 0 1 -1.7,-5.2ZM-1.2,-7.6H1.2')
        if (detail === 'low' && level <= .1) path('M0,-2.2V1.8M0,4.5V4.6',1.7)
        else {
          const h = Math.max(2.6, 8.6 * level)
          c.beginPath(); c.roundedRect(-2.3,5.3-h,4.6,h,1.2,1.2); c.fill()
        }
      }
      break
    case 'box': path('M0,-7.4L6.6,-3.7L6.6,3.7L0,7.4L-6.6,3.7L-6.6,-3.7ZM-6.4,-3.6L0,0L6.4,-3.6M0,.4L0,7.2'); break
    case 'bell':
      path('M-6.4,4.4L6.4,4.4M-4.7,4.2C-4.7,-1 -5.2,-6.6 0,-6.6C5.2,-6.6 4.7,-1 4.7,4.2M-1.7,7C-.8,7.9 .8,7.9 1.7,7')
      if (detail === 'dnd') path('M-7,-6L7,7')
      break
    case 'apps': path('M-6.4,-6.4H-1.5V-1.5H-6.4ZM1.5,-6.4H6.4V-1.5H1.5ZM-6.4,1.5H-1.5V6.4H-6.4ZM1.5,1.5H6.4V6.4H1.5Z'); break
    case 'wifi':
      arc(0,4.9,10.2,-pi*.75,-pi*.25,pen,level >= 3 ? 1 : 0)
      arc(0,4.9,5.7,-pi*.75,-pi*.25,pen,level >= 2 ? 1 : 0)
      arc(0,4.5,.68,0,2*pi,1.35,level > 0 ? 1 : 0)
      break
    case 'wired': path('M-5,-7H5V0H-5ZM0,0V5M-8,5H8M-8,3V7M8,3V7'); break
    case 'bt': path('M-4.3,-3.9L4.3,3.9L0,7.4L0,-7.4L4.3,-3.9L-4.3,3.9'); break
    case 'gauge':
      c.translate(0,1); arc(0,0,7,pi*.78,pi*2.22,pen)
      if (level) path(detail === 'power-saver' ? 'M0,.4L-3,-3' : detail === 'performance' ? 'M0,.4L3,-3' : 'M0,.4V-3.6')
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
