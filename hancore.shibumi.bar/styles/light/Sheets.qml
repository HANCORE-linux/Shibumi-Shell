pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Commons as Commons
import "Paper.js" as Paper

Item {
  id: root
  required property var palette
  required property var runs
  required property bool onRight
  required property real k
  required property real center
  readonly property var blurRows: {
    if (!palette.glass || !visible || !QsWindow.window) return undefined
    const rows = []
    for (const [i,run] of (moving || runs).entries()) {
      const chain = run.parts[0].chain, wind = windy && !moving ? pages.itemAt(i)?.wind : null
      Paper.blurSheet(rows, center, run.top + shift(run,false), run.bottom + shift(run,true),
        palette.sheetHalf, wind?.pin ?? chain?.pivot, wind ? strength * Paper.breeze(player.item?.seconds ?? 0, wind.gust) : swing * (chain?.angle ?? 0))
    }
    return rows
  }
  onBlurRowsChanged: palette.updateBlur(QsWindow.window, root, blurRows)
  readonly property color cord: palette.cord
  readonly property real hole: Math.max(2.7, 7 - 3.2 * (1-k)/.34)

  required property Item ink
  property var previous: []
  property var beforeUnload: []
  property var moving
  property var pieces
  property real time: 1
  readonly property bool animate: !Commons.Style.reduceMotion && (Commons.Style.duration?.(1) ?? 1) > 0
  onAnimateChanged: if (!animate) { settle.stop(); playing = ''; preview = false }
  onRunsChanged: {
    // A reordered block unloads its old delegates one polish before the new ones arrive.
    const plan = animate && Paper.motion(previous, runs, onRight ? 1 : -1, hole, beforeUnload)
    beforeUnload = previous
    previous = runs
    if (!plan) return
    settle.stop()
    moving = runs
    pieces = plan
    settle.start()
  }
  NumberAnimation on time {
    id: settle
    running: false; from: 0; to: 1; duration: root.pieces?.some(p => p.chain.kick) ? 980 : 540
    onStopped: { root.moving = null; root.pieces = null }
  }
  required property bool available
  required property bool occupied
  readonly property string choice: palette.stateService?.config?.v3PaperAnimation ?? ''
  property string playing: ''
  property real strength: 1
  property bool loaded: false
  Component.onCompleted: loaded = true
  property bool preview: false
  onChoiceChanged: { preview = loaded && !!choice; player.item?.choose() }
  Loader {
    id: player
    active: root.animate && (!!root.choice || !!root.playing)
    sourceComponent: Item {
      id: cycle
      property real seconds: 0
      property double start: 0
      property bool due: false
      function choose() { if (root.playing) { run.stop(); fade.start() } wait() }
      NumberAnimation { id: fade; target: root; property: 'strength'; to: 0; duration: 280; onFinished: root.playing = '' }
      function wait() { due = false; if (root.choice) pause.restart() }
      Component.onCompleted: wait()
      Timer { id: pause; interval: root.preview ? 2000 : 30000; onTriggered: cycle.due = true }
      readonly property bool ready: due && !!root.choice && !root.playing && root.available
        && !settle.running && (root.preview || !root.occupied)
      onReadyChanged: if (ready) Qt.callLater(begin)
      function begin() {
        if (!ready) return
        due = false; root.preview = false; start = Date.now(); seconds = 0
        root.strength = 1; root.playing = root.choice; run.start()
      }
      Timer {
        id: run
        interval: root.duration
        onTriggered: { if (!root.preview) cycle.wait(); root.playing = '' }
      }
      // The compositor takes integral regions. Sample only as fast as the
      // edge can move a pixel, backing off as the pendulum settles.
      Timer {
        running: root.windy && root.palette.glass; repeat: true
        interval: cycle.seconds < 2 ? 31 : cycle.seconds < 4 ? 48 : 96
        onTriggered: cycle.seconds = (Date.now() - cycle.start) / 1000
      }
    }
  }
  readonly property bool windy: playing === 'breeze'
  readonly property int duration: windy ? 6600 : 11000
  // A single dirty-driven texture for all strips, separate from the moving
  // paper. Never poll, freeze, or re-grab the individual signs.
  Loader {
    id: printLayer
    active: !!root.playing && !root.moving
    visible: false
    sourceComponent: ShaderEffectSource { sourceItem: root.ink; hideSource: true; smooth: true }
  }
  readonly property real spring: moving ? Math.exp(-10*time) * (Math.cos(10*time) + Math.sin(10*time)) : 0
  readonly property real swing: moving ? Math.sin(2*Math.PI*time) * (1-time) : 0
  function shift(r, last) { return moving && r ? spring * r.parts[last ? r.parts.length-1 : 0].dy : 0 }
  component Pivot: Rotation {
    required property var part
    required property real top
    origin.x: root.palette.sheetHalf; origin.y: (part?.chain?.pivot ?? 0) - top
    angle: root.swing * (part?.chain?.angle ?? 0) * 180/Math.PI
  }
  Repeater {
    id: pages
    model: root.runs.length
    delegate: Item {
      id: sheet
      required property int index
      readonly property var run: (root.moving || root.runs)[index]
      readonly property var above: (root.moving || root.runs)[index-1]
      // Uncut neighbours share one pin, period and arrival time.
      readonly property Item wind: !root.windy || !run ? null : !index || run.cut ? sheet : pages.itemAt(index-1)?.wind ?? null
      readonly property real pin: y + root.hole
      readonly property real length: {
        let i = index
        while (root.runs[i+1] && !root.runs[i+1].cut) ++i
        return (root.runs[i]?.bottom ?? 0) - pin
      }
      readonly property vector4d gust: page.chain
      readonly property real room: Math.max(0, y - (above?.bottom ?? 0) - root.shift(above,true))
      x: (root.width-width)/2; width: 2*root.palette.sheetHalf
      y: (run?.top ?? 0) + root.shift(run,false)
      height: Math.max(1, (run?.bottom ?? y) + root.shift(run,true) - y)
      ShaderEffect {
        id: page
        transform: Pivot { part: sheet.run?.parts[0]; top: sheet.y + page.y; origin.x: page.width/2 }
        x: -14; y: -Math.max(14, sheet.room); width: parent.width + 28; height: parent.height - y + 16
        readonly property vector4d bounds: Qt.vector4d(width, height, -y, sheet.height)
        readonly property vector4d edge: Qt.vector4d(root.onRight ? 1 : -1, root.palette.dark ? .07 : .5,
          root.palette.pillBorderWidth, root.palette.castShadow ? .45 : 0)
        readonly property vector4d thread: Qt.vector4d(sheet.run?.cut ? .5 : sheet.room, root.hole, root.palette.sheetHalf, sheet.index)
        readonly property color paper: root.palette.plateFill
        readonly property color border: root.palette.shellBorder
        readonly property color cord: root.cord
        readonly property var signs: printLayer.item
        readonly property vector4d strip: Qt.vector4d(root.width,root.height,sheet.y,root.windy ? -root.strength : root.strength)
        readonly property vector4d chain: {
          const pin = sheet.wind, len = Math.max(60,pin?.length ?? 0)
          return Qt.vector4d(edge.x*Math.min(.085,11/len),2*Math.PI/(1.15+len/520),
            .25+(pin?.y ?? 0)/760,(pin?.pin ?? 0)-sheet.y)
        }
        readonly property color glow: root.palette.dark ? Qt.tint(cord, Qt.rgba(1,.86,.62,.38)) : Qt.rgba(1,.80,.42,1)
        fragmentShader: Qt.resolvedUrl(root.playing && !root.moving ? 'motion.frag.qsb' : 'sheet.frag.qsb')
        property real seconds: 0
        UniformAnimator on seconds { running: !!root.playing; from: 0; to: root.duration/1000; duration: root.duration }
      }
      Loader {
        z: -1 // The loop goes behind the sheet; the shader draws the front strand.
        active: !!sheet.run?.cut
        width: parent.width; y: -sheet.room; height: sheet.room + root.hole + 2
        sourceComponent: Canvas {
          readonly property color cord: root.cord
          readonly property real room: sheet.room
          readonly property string end: root.palette.stateService?.config?.v3ThreadEnd ?? 'loop'
          onEndChanged: requestPaint()
          onRoomChanged: requestPaint()
          onCordChanged: requestPaint()
          onPaint: Paper.drawThread(getContext('2d'), width, cord, end, root.hole, room)
        }
      }
    }
  }
  // Temporary snapshots move the ink, not the live hit areas beneath it.
  Repeater {
    model: root.pieces || []
    delegate: ShaderEffectSource {
      id: sign
      required property var modelData
      sourceItem: root.ink; hideSource: true; live: modelData.key === 'G2'
      opacity: root.ink.opacity
      sourceRect: Qt.rect(x, modelData.y, width, height)
      x: (root.width-width)/2; width: 2*root.palette.sheetHalf; height: modelData.end - modelData.y
      y: modelData.y + root.spring * modelData.dy
      transform: Pivot { part: sign.modelData; top: sign.y }
    }
  }
}
