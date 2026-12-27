.pragma library

// The lower sign owns the seam. 0 joined, 1 threaded, 2 cut. Composite
// providers keep one hit host but expose their inner seams in reading order.
function parts(cell) {
  const id = cell.modelData, w = cell.widget
  if (id === 'G3') return w.sideSigns.map(key => [key, 29])
  if (id === 'G8') return w.showWeather ? [[id,29], ['G8.clock',80]] : [['G8.clock',80]]
  return [[id, id === 'G1' ? 37 : id === 'G2' ? 29 * w.renderedWorkspaceCount : 29]]
}

// Reserve 16px at each edge and 13px between blocks. Only the sheet ends
// and internal threads scale; measure them before applying either scale.
function fit(height, top, before, clock, after, bottom) {
  const room = height - 2*(16 + 13), floor = 900 - 2*(16 + 13)
  const down = clock.compactInk ? 40 : 0
  const upper = top.compactInk + before.compactInk + clock.compactInk - down
  const lower = bottom.compactInk + after.compactInk + down
  const above = top.gaps + before.gaps + clock.gaps + 13 + 18
  const below = bottom.gaps + after.gaps + 5 + 18
  const ink = Math.max(1, upper + lower), gaps = above + below
  // Shorten threads before shrinking ink below .72; below the 900px fit the lanes scroll.
  const ordinary = Math.max(.66, Math.min(1, (room - ink) / gaps))
  const k = Math.min(ordinary, Math.max(.35, (Math.max(floor,room) - .72*ink) / gaps))
  const minimum = Math.max(.59, Math.min(.72, (floor - gaps*k) / ink))
  const f = Math.max(minimum, Math.min(1, (room - gaps*k) / ink))
  const low = upper*f + above*k - room/2, high = room/2 - lower*f - below*k
  const offset = low > high + .001 ? 0 : Math.max(low, Math.min(0, high))
  return { k, f, offset }
}

// Inscribe whole logical pixels in sheet.frag's 2px corners. Use the same
// outline for cards and strips, never the shader quad (which includes cord).
function blurSheet(rows, cx, top, bottom, half, pivot, angle) {
  function add(left, right, y, end) {
    const x = Math.ceil(left), width = Math.floor(right) - x
    if (width > 0 && end > y) rows.push({x, y, width, height: end-y})
  }
  if (!angle) {
    for (let inset = 0; inset <= 2; ++inset) {
      const dy = 2 - Math.sqrt(4 - (2-inset)**2)
      add(cx-half+inset, cx+half-inset, Math.ceil(top+dy), Math.floor(bottom-dy))
    }
    return
  }
  // During a swing inscribe short horizontal bands in the rotating sheet.
  const c = Math.cos(angle), slope = Math.tan(angle), pad = Math.abs(Math.sin(angle))*half
  const end = Math.floor(pivot + (bottom-2-pivot)*c - pad)
  const x = y => cx - (y-pivot)*slope
  // Split only where the edge moves by about one pixel.
  const step = Math.max(8, Math.floor(1/Math.abs(slope)))
  for (let y = Math.ceil(pivot + (top+2-pivot)*c + pad); y < end; y += step) {
    const next = Math.min(end, y+step), a = x(y), b = x(next)
    add(Math.max(a,b)-half/c, Math.min(a,b)+half/c, y, next)
  }
}

function archHeight(room) { return Math.min(8, room * .55) }

// A cut and the settings samples share the path, stroke and shadow. The
// existing cut canvas clips the return strand at the upper strip's edge.
function drawThread(c, width, cord, end, hole, room) {
  const sample = room === undefined
  c.reset(); c.translate(width/2, 0); c.lineCap = 'round'; c.beginPath()
  function loop(y, h) {
    const sign = h < 0 ? -1 : 1, start = y - sign*hole
    c.moveTo(0,start)
    c.bezierCurveTo(-5.4,y-sign,-4.4,y+h,0,y+h)
    c.bezierCurveTo(4.4,y+h,5.4,y-sign,0,start)
  }
  if (sample || room > (end === 'loop' ? 24 : 40)) {
    if (end === 'loop') loop(0,8)
    else if (end === 'coil') {
      c.moveTo(0,-2)
      for (let i=0; i<=60; ++i) {
        const a = Math.PI*(4.3*i/60-.5), r = 7-5.9*i/60
        c.lineTo(Math.cos(a)*r,9.5+Math.sin(a)*r)
      }
    } else if (end === 'bow') {
      c.moveTo(0,-2); c.lineTo(0,6)
      for (const s of [-1,1]) {
        c.bezierCurveTo(4*s,1,10.5*s,0,10*s,5.2)
        c.bezierCurveTo(9.6*s,9.6,4*s,8.4,0,6)
      }
      c.bezierCurveTo(-1,10,-3.4,12,-4.6,16)
      c.moveTo(0,6); c.bezierCurveTo(1,10,3,11.4,4,15)
    } else {
      const l = sample ? 13 : Math.min(30,room*.3)
      c.moveTo(0,0); c.bezierCurveTo(0,l*.4,-5.6,l*.6,-2.6,l)
      c.lineTo(-1,l+3); c.moveTo(-2.6,l); c.lineTo(-4,l+3.2)
    }
  }
  if (!sample) loop(room,-archHeight(room))
  c.translate(.9,.6); c.strokeStyle = 'rgba(0,0,0,.33)'; c.lineWidth = 2.2; c.stroke()
  c.translate(-.9,-.6); c.strokeStyle = cord; c.lineWidth = 1.5; c.stroke()
}

function sheets(lanes, k) {
  const runs = [], gaps = [], limit = lanes[4].y + lanes[4].height
  let run, previous
  for (const lane of lanes) {
    const block = lane.block || lane, edge = block === lane ? 0 : lane.y - lane.contentY
    const origin = edge + block.y
    if (lane === lanes[4]) run = null
    for (const part of block.layout.pieces) {
      const y = Math.max(lane.y, origin + part.y), end = Math.min(lane.y + lane.height, origin + part.end)
      if (end <= y) continue
      // When a lane scrolls past a seam, hide the clipped seam rather than
      // laying a second sheet over the fixed clock.
      const boundary = !run, gap = Math.max(boundary ? 1 : 0, part.gap)
      const clipped = previous !== undefined && gap && y - previous < 29*k - .001
      const top = Math.max(0, y - 13*k)
      if (previous !== undefined && !clipped && origin + part.y >= lane.y - .001) {
        if (boundary) {
          const start = runs[runs.length - 1].bottom
          const end = gap === 2 ? top - archHeight(top - start) : top
          gaps.push({ key: part.key, boundary, gap, start, end, y: (start + end)/2,
            signEnd: previous, signStart: y })
        } else gaps.push({ key: part.key, boundary, gap, above: run.parts[run.parts.length - 1].key,
          y: (previous + y)/2 - (gap ? 4*k : 0) })
      }
      previous = end
      if (!run || (gap && !clipped)) {
        run = { parts: [], top, cut: runs.length > 0 && part.gap === 2 }
        runs.push(run)
      }
      run.parts.push({ key: part.key, y, end })
      run.bottom = Math.min(limit, end + 5*k)
    }
    if (lane === lanes[0]) run = null
  }
  return { runs, gaps }
}

// Glass follows the render-thread pendulum with the same chain parameters.
function breeze(t, chain) {
  const s = t - chain.z
  if (s <= 0 || t >= 6.5) return 0
  const u = Math.min(1, s/.5, (6.5-t)/1.1)
  return chain.x*u*u*(3-2*u)*Math.exp(-.62*s)*Math.sin(chain.y*s)
}

// Only a change of order or seam, never a new reading or a newly visible sign.
function motion(old, runs, side, hole, beforeUnload) {
  const count = list => list.reduce((n,r) => n + r.parts.length, 0)
  if (count(old) < count(runs)) old = beforeUnload
  if (count(old) !== count(runs)) return null
  const previous = {}, pieces = []
  const keys = list => list.map(r => [r.cut, ...r.parts.map(p => p.key)])
  if (JSON.stringify(keys(old)) === JSON.stringify(keys(runs))) return null
  for (const r of old) for (const p of r.parts) previous[p.key] = p
  let chain
  for (const r of runs) {
    const first = r.parts[0]
    if (!chain || r.cut) chain = { pivot: r.top + hole, kick: r.cut && !old.some(o => o.cut && o.parts[0].key === first.key) }
    chain.angle = chain.kick ? side * Math.min(.13, 26 / Math.max(1, r.bottom - chain.pivot)) : 0
    for (const p of r.parts) {
      const from = previous[p.key]
      if (!from) return null
      p.dy = Math.max(-40, Math.min(40, from.y - p.y))
      p.chain = chain
      pieces.push(p)
    }
  }
  return pieces.some(p => p.dy || p.chain.kick) ? pieces : null
}
