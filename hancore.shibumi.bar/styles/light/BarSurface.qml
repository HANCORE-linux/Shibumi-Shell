pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "." as Light

Rectangle {
  id: root

  required property var bar
  required property var paletteTokens
  property var layoutSession: null
  property string screenName: ""

  color: paletteTokens.plateFill
  border.width: paletteTokens.pillBorderWidth
  border.color: paletteTokens.shellBorder

  // The input strip is the entire plate; never include the glow overhang.
  readonly property var blurRows: paletteTokens.glass && QsWindow.window && visible
    ? [{ x: parent.x, y: 0, width, height }] : undefined
  onBlurRowsChanged: paletteTokens.updateBlur(QsWindow.window, root, blurRows)

  // Side order never moves providers in the host. Unplaced widgets start at
  // the top. Multiple instances keep their occurrence in native order.
  readonly property var blocks: {
    const order = bar.layoutController.order
    const result = { left: [], center: [], right: [] }
    const foreign = new Map(), counts = new Map()
    for (const region of Object.keys(result)) {
      for (const entry of bar.unassignedLayoutEntries(region)) {
        const name = bar.entryId(entry), key = 'G:' + name
        if (bar.widgetAllowsMultiple(name)) {
          const n = (counts.get(key) || 0) + 1
          counts.set(key, n)
          const id = key + '#' + n
          foreign.set(id, { id, entry })
        } else foreign.set(key, { id: key })
      }
    }
    for (const region of Object.keys(result)) {
      for (const id of order[region]) {
        if (!id.startsWith('G:')) result[region].push({ id })
        else if (foreign.has(id)) {
          result[region].push(foreign.get(id))
          foreign.delete(id)
        }
      }
    }
    result.left.push(...foreign.values())
    return result
  }
  readonly property int pivotIndex: blocks.center.findIndex(e => e.id === 'G8')
  readonly property alias lightSurface: surface.item
  Loader {
    id: surface
    sourceComponent: root.bar.activeStyle.tooltipSurfaceComponent
    onLoaded: item.anchor = root
  }
  readonly property alias signTokens: marks
  Light.SignTokens {
    id: marks
    palette: root.paletteTokens
    editing: !!root.layoutSession?.editing
    mini: false
    readonly property bool cramped: top.extent + before.extent + clock.layout.anchor > root.height / 2
      || clock.layout.normal - clock.layout.anchor + after.extent + bottom.extent > root.height / 2
    readonly property real gapTarget: fitGaps(after.room, after.pad, after.block.layout, bottom.block.layout)
    function settle() {
      mini = cramped
      compactGapScale = gapTarget
    }
    onGapTargetChanged: Qt.callLater(settle)
    onCrampedChanged: Qt.callLater(settle)
  }

  // The two halves of the centre scroll independently of the clock. Give
  // each occupied run room even when both want the entire half-screen.
  component Lane: Flickable {
    id: lane
    property alias block: strip
    property alias entries: strip.entries
    property int pad: 0
    property bool fromEnd: false
    readonly property real extent: strip.layout.normal + pad
    readonly property real end: contentHeight - height
    width: root.width
    contentHeight: Math.max(height, strip.height + pad)
    interactive: end > 0.001
    clip: interactive
    boundsBehavior: Flickable.StopAtBounds
    property real previousEnd: 0
    onEndChanged: if (height > 0) Qt.callLater(alignEnd)
    function alignEnd() {
      contentY = fromEnd && contentY >= previousEnd - 0.5 ? end : Math.min(end, contentY)
      previousEnd = end
    }
    Light.Block {
      id: strip
      viewport: lane
      bar: root.bar
      marks: root.signTokens
      screenName: root.screenName
      width: root.width
      y: lane.fromEnd ? lane.contentHeight - lane.pad - height : lane.pad
    }
  }
  Item {
    anchors.fill: parent
    enabled: !marks.editing
    Lane {
      id: top
      entries: root.blocks.left
      pad: marks.start - marks.startAbove
      height: before.y
    }
    Lane {
      id: before
      entries: root.blocks.center.slice(0, root.pivotIndex)
      fromEnd: true
      y: clock.y - height
      height: Math.min(block.height, Math.max(clock.y / 2, clock.y - top.extent))
    }
    Light.Block {
      id: clock
      bar: root.bar
      screenName: root.screenName
      entries: [{ id: 'G8' }]
      width: parent.width
      marks: root.signTokens
      y: parent.height / 2 - pivot
    }
    Lane {
      id: after
      entries: root.blocks.center.slice(root.pivotIndex + 1)
      pad: clock.height ? marks.mediaGap - marks.mediaAbove - marks.clockPad : 0
      y: clock.y + clock.height
      readonly property real room: parent.height - y
      height: Math.min(block.height + pad, Math.max(room / 2, room - bottom.extent))
    }
    Lane {
      id: bottom
      entries: root.blocks.right
      fromEnd: true
      pad: marks.foot
      y: after.y + after.height
      height: parent.height - y
    }
  }

  Loader {
    anchors.fill: parent
    active: marks.editing
    sourceComponent: Light.Editor {
      plate: root
      lanes: [top, before, after, bottom]
    }
  }

  // Edge profile of the prototype's 14px blur, offset two pixels inward.
  Rectangle {
    id: shadow
    visible: root.paletteTokens.castShadow
    readonly property color tint: root.paletteTokens.shade
    function fade(a) { return Qt.rgba(tint.r, tint.g, tint.b, tint.a * a) }
    readonly property bool onRight: root.bar.position === "right"
    x: onRight ? -width : root.width
    width: 22
    height: root.height
    rotation: onRight ? 180 : 0
    gradient: Gradient {
      orientation: Gradient.Horizontal
      GradientStop { position: 0; color: shadow.fade(0.61) }
      GradientStop { position: 0.3; color: shadow.fade(0.26) }
      GradientStop { position: 0.6; color: shadow.fade(0.055) }
      GradientStop { position: 1; color: shadow.fade(0) }
    }
  }
}
