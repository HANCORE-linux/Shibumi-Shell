.pragma library

// The lower sign owns the seam. 0 joined, 1 threaded, 2 cut. Composite
// providers keep one hit host but expose their inner seams in reading order.
function parts(cell) {
  const id = cell.modelData, w = cell.widget
  if (id === 'G3') return [[id, w.updatePresented], ['G3.bell', w.notificationPresented], ['G3.tray', w.trayPresented]]
    .filter(p => p[1]).map(p => [p[0], 27])
  if (id === 'G8') return w.showWeather ? [[id,32], ['G8.clock',80]] : [['G8.clock',80]]
  return [[id, cell.lightRow?.normal ?? (id === 'G1' ? 37 : id === 'G2' ? 28.6 * w.renderedWorkspaceCount
    : id === 'G9' ? 30 : 28)]]
}

// Each half pays for both facing sheet ends. Only the outer edge stays fixed.
function fit(height, top, before, clock, after, bottom) {
  const half = (a,b,face,margin) => ({room: height/2 - 16,
    ink: a.compactInk + b.compactInk + face, gaps: a.gaps + b.gaps + 29 + margin})
  const down = clock.compactInk ? 40 : 0
  const halves = [half(top,before,clock.compactInk - down,13), half(bottom,after,down,5)]
  halves[0].gaps += clock.gaps
  // Preserve the usual compression first. Many cuts can consume more than
  // half the available height in thread alone. Shorten those ends before
  // shrinking the ink further; below the 900px fit the lanes scroll.
  const floor = 900/2 - 16
  const ordinary = Math.max(.66, Math.min(1, ...halves.map(h => (h.room - h.ink) / h.gaps)))
  const k = Math.min(ordinary, ...halves.map(h => Math.max(.35, (Math.max(floor,h.room) - .72*h.ink) / h.gaps)))
  const inkFit = room => Math.min(...halves.map(h => (room - h.gaps*k) / Math.max(1,h.ink)))
  const minimum = Math.max(.59, Math.min(.72, inkFit(floor)))
  const f = Math.max(minimum, Math.min(1, inkFit(height/2 - 16)))
  return { k, f }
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
      if (previous !== undefined && !clipped && origin + part.y >= lane.y - .001)
        gaps.push({ key: part.key, boundary, gap, y: (previous + y)/2 - (gap && !boundary ? 4*k : 0) })
      previous = end
      if (!run || (gap && !clipped)) {
        run = { top: Math.max(0, y - 13*k), cut: runs.length > 0 && part.gap === 2 }
        runs.push(run)
      }
      run.bottom = Math.min(limit, end + 5*k)
    }
    if (lane === lanes[0]) run = null
  }
  return { runs, gaps }
}
