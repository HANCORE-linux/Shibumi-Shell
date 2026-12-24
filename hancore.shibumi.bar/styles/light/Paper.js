.pragma library

// The lower sign owns the seam. 0 joined, 1 threaded, 2 cut. Composite
// providers keep one hit host but expose their inner seams in reading order.
var seams = { G3: 1, G9: 1, 'G3.bell': 0, 'G3.tray': 0, 'G8.clock': 0 }
function gap(id, boundary = false) { return Math.max(boundary ? 1 : 0, seams[id] || 0) }
function parts(cell) {
  const id = cell.modelData, w = cell.widget
  if (id === 'G3') return [[id, w.updatePresented], ['G3.bell', w.notificationPresented], ['G3.tray', w.trayPresented]]
    .filter(p => p[1]).map((p,i) => [i ? p[0] : id, 27])
  if (id === 'G8') return w.showWeather ? [[id,32], ['G8.clock',80]] : [[id,80]]
  return [[id, cell.lightRow?.normal ?? (id === 'G1' ? 37 : id === 'G2' ? 28.6 * w.renderedWorkspaceCount
    : id === 'G9' ? 30 : id === 'G10' ? 28 : cell.demand)]]
}

// Only unscaled demands enter the two inequalities. Foreign widgets and
// the outer edge stay fixed. Each half pays for both facing sheet ends.
function fit(height, top, before, clock, after, bottom) {
  const half = (a,b,face,margin) => ({room: height/2 - 16 - a.fixed - b.fixed,
    ink: a.compactInk + b.compactInk + face, gaps: a.gaps + b.gaps + 29 + margin})
  const down = clock.compactInk ? 40 : 0
  const halves = [half(top,before,clock.compactInk - down,13), half(bottom,after,down,5)]
  halves[0].gaps += clock.gaps
  const k = Math.max(.66, Math.min(1, ...halves.map(h => (h.room - h.ink) / h.gaps)))
  const f = Math.max(.72, Math.min(1, ...halves.map(h => (h.room - h.gaps*k) / Math.max(1,h.ink))))
  return { k, f }
}

function sheets(lanes, k) {
  const runs = []
  let run
  for (const lane of lanes) {
    const block = lane.block || lane, edge = block === lane ? 0 : lane.y - lane.contentY
    const origin = edge + block.y
    if (lane === lanes[4]) run = null
    for (const part of block.layout.pieces) {
      const y = Math.max(lane.y, origin + part.y), end = Math.min(lane.y + lane.height, origin + part.end)
      if (end <= y) continue
      if (!run || part.gap) {
        run = { top: y - 13*k, cut: runs.length > 0 && part.gap === 2 }
        runs.push(run)
      }
      run.bottom = end + 5*k
    }
    if (lane === lanes[0]) run = null
  }
  return runs
}
