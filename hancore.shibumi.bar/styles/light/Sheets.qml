pragma ComponentBehavior: Bound

import QtQuick

Item {
  id: root
  required property var palette
  required property var runs
  required property bool onRight
  required property real k
  readonly property color cord: Qt.darker(palette.accent, 1.14)
  readonly property real hole: 7 - 3.2 * (1-k)/.34

  Repeater {
    model: root.runs.length
    delegate: Item {
      id: sheet
      required property int index
      readonly property var run: root.runs[index]
      readonly property real room: y - (root.runs[index-1]?.bottom ?? 0)
      x: root.width/2 - 19; width: 38
      y: run?.top ?? 0; height: (run?.bottom ?? y) - y
      ShaderEffect {
        x: -14; y: -Math.max(14, sheet.room); width: parent.width + 28; height: parent.height - y + 16
        readonly property vector4d bounds: Qt.vector4d(width, height, -y, sheet.height)
        readonly property vector4d edge: Qt.vector4d(root.onRight ? 1 : -1, root.palette.dark ? .07 : .5,
          root.palette.pillBorderWidth, root.palette.castShadow ? .45 : 0)
        readonly property vector4d thread: Qt.vector4d(sheet.room, root.hole, sheet.run?.cut ? 0 : 1, sheet.index)
        readonly property color paper: root.palette.plate
        readonly property color border: root.palette.shellBorder
        readonly property color cord: root.cord
        fragmentShader: Qt.resolvedUrl('sheet.frag.qsb')
      }
      Loader {
        active: !!sheet.run?.cut
        width: parent.width; y: -sheet.room; height: sheet.room + root.hole + 2
        sourceComponent: Canvas {
          readonly property color cord: root.cord
          onCordChanged: requestPaint()
          onPaint: {
            const c = getContext('2d'), r = sheet.room, t = r - Math.min(8,r*.55), l = Math.min(30,r*.3)
            c.reset(); c.lineCap = 'round'; c.beginPath()
            if (r > 40) {
              c.moveTo(19,0); c.bezierCurveTo(19,l*.4,14,l*.6,16,l)
              c.lineTo(17.6,l+3); c.moveTo(16,l); c.lineTo(14.6,l+3)
            }
            c.moveTo(19,r+root.hole); c.bezierCurveTo(13.6,r+1,14.6,t,19,t)
            c.bezierCurveTo(23.4,t,24.4,r+1,19,r+root.hole)
            c.strokeStyle = cord; c.lineWidth = 1.5; c.stroke()
          }
        }
      }
    }
  }
}
