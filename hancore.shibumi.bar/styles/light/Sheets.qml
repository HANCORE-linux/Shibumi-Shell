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
    for (const run of moving || runs) {
      const chain = run.parts[0].chain
      Paper.blurSheet(rows, center, run.top + shift(run,false), run.bottom + shift(run,true),
        palette.sheetHalf, chain?.pivot, swing * (chain?.angle ?? 0))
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
  onAnimateChanged: if (!animate) settle.stop()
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
    model: root.runs.length
    delegate: Item {
      id: sheet
      required property int index
      readonly property var run: (root.moving || root.runs)[index]
      readonly property var above: (root.moving || root.runs)[index-1]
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
        fragmentShader: Qt.resolvedUrl('sheet.frag.qsb')
      }
      Loader {
        z: -1 // The loop goes behind the sheet; the shader draws the front strand.
        active: !!sheet.run?.cut
        width: parent.width; y: -sheet.room; height: sheet.room + root.hole + 2
        sourceComponent: Canvas {
          readonly property color cord: root.cord
          readonly property real room: sheet.room
          onRoomChanged: requestPaint()
          onCordChanged: requestPaint()
          onPaint: {
            const c = getContext('2d'), r = sheet.room, t = r - Paper.archHeight(r), l = Math.min(30,r*.3)
            c.reset(); c.translate(width/2,0); c.lineCap = 'round'; c.beginPath()
            if (r > 40) {
              c.moveTo(0,0); c.bezierCurveTo(0,l*.4,-5.6,l*.6,-2.6,l)
              c.lineTo(-1,l+3); c.moveTo(-2.6,l); c.lineTo(-4,l+3.2)
            }
            c.moveTo(0,r+root.hole); c.bezierCurveTo(-5.4,r+1,-4.4,t,0,t)
            c.bezierCurveTo(4.4,t,5.4,r+1,0,r+root.hole)
            c.translate(.9,.6); c.strokeStyle = 'rgba(0,0,0,.33)'; c.lineWidth = 2.2; c.stroke()
            c.translate(-.9,-.6); c.strokeStyle = cord; c.lineWidth = 1.5; c.stroke()
          }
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
