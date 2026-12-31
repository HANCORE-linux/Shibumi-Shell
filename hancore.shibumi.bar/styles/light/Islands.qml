pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.Commons as Commons
import "../../core" as Core

Item {
  id: root
  required property var m
  required property real offset
  required property bool onRight
  readonly property var p: m.palette
  // Keep the shader grid stable, but skip the overhang when it casts no shadow.
  clip: !p.castShadow
  readonly property var runs: m.sheets.cells ? m.sheets.runs : []
  readonly property var shown: m.sheets.shown ?? []
  readonly property var cells: m.sheets.cells ?? ({})
  readonly property int duration: Commons.Style.reduceMotion ? 0 : Commons.Style.duration?.(200) ?? 200
  // Floating expands the joined capsule concentrically; Full squares it off.
  readonly property bool joined: runs.length > 1 && runs.every((r,i) => !i || m.joins[r.key] === 0)
  property real full: joined && p.stateService.config.v3LightForm !== 'floating' ? 1 : 0
  component Join: Behavior { NumberAnimation { duration: root.duration; easing.type: Easing.OutCubic } }
  Join on full {}
  property real grow: joined && p.stateService.config.v3LightForm === 'floating' ? 1 : 0
  Join on grow {}
  readonly property real halfPlate: 15 + (width/2-15)*full + grow
  readonly property real topEdge: (shown[0]?.top ?? 0)*(1-full)
  readonly property real bottomEdge: height-(height-(shown[shown.length-1]?.bottom ?? 0))*(1-full)
  readonly property var devices: ({cpu:'G5', memory:'G4', gpu:'G17', temperature:'G16', storage:'G18',
    battery:'G12', volume:'G6', brightness:'G13'})
  readonly property var available: Object.keys(devices).filter(k => {
    const w = cells[devices[k]]?.widget
    return !!w && (k === 'gpu' ? w.telemetryAvailable && w.selectedGpu?.utilization >= 0 : k === 'temperature' ? w.temperatureC > 0
      : k === 'storage' ? w.storageSourceAvailable(w.selectedSource) : k === 'cpu' || k === 'memory' ? !!w.telemetry && w.percent >= 0 : true)
  })
  // Resolve page choices against this output's live providers, not the saved layout.
  function tileFor(unit) {
    const source = unit === 'system' || unit === 'hardware' ? m.source(unit, available) : null
    return children.find(t => t.unit === unit && (!source || t.source === source))
  }
  function sources(unit) {
    const tile = tileFor(unit)
    if (!tile) return []
    const keys = tile.device ? available : Object.keys(tile.readings).filter(k => tile.readings[k] >= 0)
    return m.palette.stateService.arcSources[unit].filter(k => keys.includes(k))
  }
  Repeater {
    model: root.runs.length
    delegate: ShaderEffect {
      id: tile
      required property int index
      readonly property var run: root.runs[index]
      visible: run?.slot >= 0
      readonly property var next: root.shown[run?.slot+1]
      readonly property var prev: root.shown[run?.slot-1]
      readonly property string unit: run?.unit ?? ''
      readonly property var w: root.cells[run?.key]?.widget
      readonly property real first: run?.top ?? 0
      readonly property real lastY: run?.bottom ?? 0
      readonly property real mid: (first+lastY)/2
      readonly property real start: prev ? (prev.bottom+first)/2 : 0
      readonly property real end: next ? (lastY+next.top)/2 : root.height
      x: -10; width: root.width+20; y: start; height: Math.max(0,end-start)
      // Animate edits, not changes in which neighbours are onscreen.
      property real above: index && root.m.joins[run?.key] === 0 ? 15 : 0
      property real below: root.m.joins[root.runs[index+1]?.key] === 0 ? 15 : 0
      Join on above {}
      Join on below {}
      readonly property real halfWidth: root.halfPlate
      readonly property vector4d bounds: Qt.vector4d(width,height,y+height/2-mid,(lastY-first)/2-15)
      // When fully joined, bridge even neighbours separated by a scrolled-out run.
      readonly property vector4d neck: Qt.vector4d(prev && (root.joined || prev === root.runs[index-1]) ? above : 0,
        next && (root.joined || next === root.runs[index+1]) ? below : 0,root.full,root.grow)
      readonly property vector4d edge: Qt.vector4d(root.topEdge-mid,root.bottomEdge-mid,
        root.p.pillBorderWidth*(1-root.full),root.onRight ? 1 : -1)
      readonly property color plate: root.p.shellFill
      readonly property color border: root.p.islandBorder
      readonly property color shadow: root.p.castShadow ? root.p.pillShadow : 'transparent'

      readonly property bool quick: unit === 'quick'
      readonly property var arc: root.m.arcs[unit]
      readonly property string mode: unit === 'menu' ? 'off' : quick ? arc?.ring ?? 'off' : arc?.light ?? 'dim'
      readonly property bool status: unit === 'status'
      readonly property bool position: status || unit === 'workspaces'
      readonly property var readings: {
        if (!w) return {}
        if (unit === 'clock') {
          const d = w.displayDate, n = d.getMinutes()
          return {minutes:n/60, day:(d.getHours()*60+n)/1440}
        }
        if (unit === 'ai') return w.lightReadings(w.provider)
        if (unit === 'media') return {track:w.track?.duration > 0 ? w.track.progress : -1, volume:root.cells.G6?.meter?.fraction}
        if (status) return {both:w.updatePresented && w.notificationPresented ? 0 : -1,
          updates:w.updatePresented ? 0 : -1, bell:w.notificationPresented ? 0 : -1}
        return {}
      }
      readonly property bool device: unit === 'hardware' || unit === 'system'
      readonly property var source: root.m.source(unit, device ? root.available.filter(k => run?.ids.includes(root.devices[k]))
        : Object.keys(readings).filter(k => readings[k] >= 0))
      readonly property var sensor: device ? root.cells[root.devices[source]]?.meter : null
      readonly property bool alarm: source === 'battery' && !!sensor?.warning
      readonly property real value: Math.max(0, Math.min(1, (device ? sensor?.fraction : readings[source]) || 0))
      readonly property int updates: status && w?.updatePresented && source !== 'bell' ? w.updateWidget?.actualUpdateCount ?? 0 : 0
      readonly property int bell: status && w?.notificationPresented && source !== 'updates' ? w.notificationCount : 0
      readonly property var cursor: unit === 'workspaces' ? w?.cursor : null
      readonly property vector4d nearSign: {
        if (!strength) return Qt.vector4d(0,0,0,0)
        if (cursor) return Qt.vector4d(cursor.first+first-mid,cursor.last+first-mid,-999,-999)
        const origin = first-mid+(lastY-first === 30 ? 15 : 19)
        const a = updates ? origin : -999, b = bell ? origin+(w.updatePresented ? 28 : 0) : -999
        return Qt.vector4d(a-5,a+5,b-5,b+5)
      }
      readonly property var sample: {
        if (mode !== 'change' || !w || (!source && !cursor)) return null
        const owner = device ? sensor?.sign?.widget : source === 'track' ? w.activePlayer : w
        if (!owner || (cursor && w.focusedWorkspaceId < 0)) return null
        if (source === 'cpu' && !owner.telemetry?.cpuHistory?.length) return null
        if (source === 'memory' && owner.telemetry?.memorySampleReady === false) return null
        if (status && source !== 'bell') {
          const service = w.updateWidget?.updateService
          if (!service || service.packageState?.state === 'loading' || service.themeState?.checkedEpoch === 0)
            return source === 'both' ? {owner, key:'bell-only', value:bell} : null
        }
        const id = owner.providerId ?? owner.selectedDeviceId ?? owner.selectedSource ?? ''
        return {owner, key:unit+':'+source+':'+id, hardware:unit === 'hardware',
          value:cursor ? w.focusedWorkspaceId : status ? updates+':'+bell
            : source === 'track' ? w.title+':'+w.artist+':'+w.playing : value}
      }
      property var last
      // Let the run, its owner and the dependent readings settle together.
      onSampleChanged: Qt.callLater(compare)
      function compare() { if (typeof root?.m?.observe === 'function') last = root.m.observe(last, sample, flash) }
      Timer { id: flash; interval: 1100 }
      readonly property var frame: alarm ? null : root.p.frame
      // The menu paints its own lit circle; only supply its track when the light is off.
      readonly property color rail: unit === 'menu' && root.m.arcs.menu?.light !== 'off'
        ? 'transparent' : frame?.rail ?? root.p.track
      readonly property color ink: alarm ? root.p.warning : frame?.lit ?? (position || quick ? root.p.hot : root.p.core)
      readonly property real strength: alarm || mode === 'bright' ? 1
        : mode === 'dim' ? Math.max(position || quick ? .5 : .66, frame?.strength ?? 0)
        : mode === 'change' && flash.running ? frame?.flash ?? .9 : 0
      readonly property vector4d light: Qt.vector4d(!strength ? 0 : alarm ? Math.max(.01,value)
        : source === 'track' && mode === 'change' ? 1 : value, strength, position ? 1 : quick ? 2 : 0,
        !alarm && (arc?.edge ? arc.edge === 'soft' : position) ? 1 : 0)
      fragmentShader: Qt.resolvedUrl('island.frag.qsb')
    }
  }
  required property bool hidden
  Loader {
    id: effects
    anchors.fill: parent
    readonly property int mode: root.p.stateService?.config?.v3LightEffect ?? 0
    active: mode && !root.hidden && !root.m.editing && root.shown.length > 1 && !root.joined
    sourceComponent: Core.GapLight {
      cutting: root.m.cutting
      tokens: root.p
      mode: effects.mode
      vertical: true
      islands: {
        // Match the neck test above: don't bridge over a scrolled-out tile.
        const result = []
        let last
        for (const run of root.runs) {
          if (run.slot < 0) { last = null; continue }
          if (last && root.m.joins[run.key] === 0) last.end = run.bottom
          else {
            last = {start:run.top, end:run.bottom}
            result.push(last)
          }
        }
        return result
      }
    }
  }
  // Inscribe columns in the round ends, and extend only through the live neck.
  readonly property var blurRows: {
    if (!p.glass || !visible || !QsWindow.window) return undefined
    const result = [], cx = offset+width/2
    function add(r,a,b) {
      const y = Math.max(0,Math.ceil(a)), h = Math.min(height,Math.floor(b))-y
      if (h > 0 && r > 0) result.push({x:cx-r,y,width:2*r,height:h})
    }
    if (shown.length && (full || (joined && children.every(t => !t.visible || !t.next || t.neck.y === 15)))) {
      // Match the shader's shrinking corner radius during the morph. Inscribe
      // each column at its outer edge so no square of blur escapes the arc.
      const half = halfPlate, radius = 15*(1-full)+grow
      for (let r=Math.floor(half); r>0; --r) {
        const x = Math.max(0, r-half+radius)
        const inset = radius-Math.sqrt(Math.max(0, radius*radius-x*x))
        add(r, topEdge-grow+inset, bottomEdge+grow-inset)
        if (!x) break
      }
      return result
    }
    const radius = 15+grow
    for (const t of children) if (t.run?.slot >= 0) {
      for (let r=1; r<radius; ++r) {
        const inset = 15-Math.sqrt(radius*radius-r*r)
        add(r,Math.max(t.start,t.first+inset),Math.min(t.end,t.lastY-inset))
      }
      if (t.next && t.neck.y) add(Math.floor(t.neck.y+grow),t.lastY-15,t.next.top+15)
    }
    return result
  }
  onBlurRowsChanged: p.updateBlur(QsWindow.window,root,blurRows)
}
