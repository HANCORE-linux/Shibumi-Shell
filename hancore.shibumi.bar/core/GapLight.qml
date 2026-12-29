pragma ComponentBehavior: Bound
import QtQuick

// One clock for the whole bar. Each seam owns just its gap and two end caps;
// Pulse owns an island and its outgoing gap instead, with no uniform-array limit.
Item {
  id: root
  required property int mode
  required property var islands // ordered {start,end}, after merging
  required property var tokens
  property bool vertical: false
  property bool preview: false
  property bool playing: true
  property bool cutting: false
  readonly property bool light: tokens.family === 'v3'
  readonly property bool dark: tokens.paper.hslLightness < tokens.ink.hslLightness
  readonly property color ink: light ? tokens.accent : tokens.clear ? tokens.ink : tokens.bar.urgent
  readonly property color hot: light ? tokens.hot : tokens.mix(ink, dark ? Qt.rgba(1,1,1,1) : tokens.ink, dark ? .78 : .25)
  readonly property real lane: vertical ? 15 : height/2
  readonly property real radius: light || preview ? lane : Math.min(lane, tokens.islandRadius)
  readonly property real inset: light ? 2 : .5
  readonly property bool pulse: mode === 9
  readonly property bool still: mode === 10
  readonly property bool continuous: mode === 3 || mode === 6
  readonly property var path: {
    const tiles = []
    let distance = 0, busy = 0
    if (islands.length > 1 && lane > inset) for (const [i, island] of islands.entries()) {
      const length = island.end - island.start
      const gap = Math.max(0, (islands[i+1]?.start ?? island.end) - island.end)
      if (still) {
        // Interior halos share the gap. Give the two outside halos room too.
        const pad = i ? 0 : 10, tail = i === islands.length-1 ? 10 : 0
        tiles.push({start:island.start-pad, size:pad+length+gap+tail, length, r:Math.min(radius,length/2), gap, pad})
      } else if (pulse) {
        const r = Math.min(radius, length/2)
        const span = length-2*r + 2*(lane-r) + Math.PI*(r-inset)
        tiles.push({start:island.start, size:length+gap, length, r, offset:distance, span})
        distance += span + gap
      } else if (gap >= 6) {
        const span = mode === 1 ? 2.4 : mode === 2 ? 2.2 + gap/160 : mode === 5 ? 2.2 + gap/420 : 1.5
        const offset = tiles.length*.09
        tiles.push({start:island.end-radius, size:gap+2*radius, length:gap, r:radius, span, offset})
        busy = Math.max(busy, offset+span)
      }
    }
    return {tiles, distance, busy}
  }
  readonly property real travel: Math.max(1.1, path.distance/760)
  readonly property real cycle: still ? 4.9 : pulse ? travel+1.5 : continuous ? 3.8 : path.busy+.6
  property real clock: 0
  property int turn: 0
  readonly property int direction: playing && turn%2 ? -1 : 1
  readonly property real head: {
    if (!pulse) return 0
    if (!playing) return path.distance*.74
    const f = clock/travel
    const eased = f < 1 ? f*(.45+.55*f*(3-2*f)) : f
    const s = eased*(path.distance+30)-10
    return direction > 0 ? s : path.distance-s
  }
  visible: !cutting && path.tiles.length > 0
  Timer {
    id: tick
    running: root.visible && root.playing
    triggeredOnStart: true; repeat: true
    onTriggered: {
      const now = Date.now()/1000, at = now%root.cycle
      root.turn = Math.floor(now/root.cycle)%998
      const rest = !root.continuous && at >= (root.still ? 3.4 : root.pulse ? root.travel+.55 : root.path.busy)
      root.clock = rest ? -1 : root.continuous ? now%600 : at
      const fast = root.still ? at > 2 && at < 2.4 : root.pulse || root.mode === 1 || root.mode === 4
      interval = rest ? Math.max(16, (root.cycle-at)*1000) : fast ? 16 : 33
    }
  }
  Repeater {
    model: root.path.tiles.length
    delegate: ShaderEffect {
      required property int index
      readonly property var tile: root.path.tiles[index] ?? {start:0, size:0, length:0, r:0, offset:0, span:1}
      readonly property real phase: !root.playing ? [0,.09,.55,.81,.65,.44,.5][root.mode] ?? .5
        : root.pulse || root.still || root.mode === 6 ? .5 : root.continuous ? (root.clock/3.8+index*.05)%1
        : (root.clock-tile.offset)/tile.span
      readonly property real front: root.pulse ? root.head-tile.offset : 0
      visible: tile.size > 0 && (!root.playing || root.clock >= 0) && phase > 0 && phase < 1
        && (!root.pulse || (front > (root.direction > 0 ? -20 : -330)
          && front < tile.span+tile.size-tile.length+(root.direction > 0 ? 330 : 20)))
      x: root.vertical ? 0 : tile.start
      y: root.vertical ? tile.start : 0
      width: root.vertical ? root.width : tile.size
      height: root.vertical ? tile.size : root.height
      readonly property vector4d box: Qt.vector4d(width, height, tile.length, tile.r)
      readonly property vector4d beat: root.still
        ? Qt.vector4d(root.mode, tile.gap, root.playing ? root.clock : 2.28, (root.playing ? root.turn%37*7.3 : 0)+index*13.1)
        : Qt.vector4d(root.mode, phase, root.pulse ? front : root.playing ? root.clock : 1.4,
            root.pulse ? root.direction : (root.playing ? root.turn*7.3 : 0)+index*13.1)
      readonly property vector4d look: Qt.vector4d(root.vertical, root.dark, root.still ? tile.pad : tile.start+tile.r, root.inset)
      readonly property color ink: root.ink
      readonly property color hot: root.hot
      fragmentShader: Qt.resolvedUrl('gap.frag.qsb')
    }
  }
}
