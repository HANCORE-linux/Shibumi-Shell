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
  for (let y = Math.ceil(pivot + (top+2-pivot)*c + pad); y < end; y += 8) {
    const next = Math.min(end, y+8), a = x(y), b = x(next)
    add(Math.max(a,b)-half/c, Math.min(a,b)+half/c, y, next)
  }
}

function archHeight(room) { return Math.min(8, room * .55) }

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
