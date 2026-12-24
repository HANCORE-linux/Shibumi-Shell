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

  // Native provider coordinates stay intact. Project foreign groups and
  // unslotted host entries to the top without moving them in V1/V2.
  readonly property var blocks: {
    const order = bar.layoutController.order
    const result = { left: [], center: [], right: [] }
    const foreign = []
    for (const region of Object.keys(result)) {
      for (const id of order[region]) {
        if (id.startsWith("G:")) foreign.push({ id })
        else result[region].push({ id })
      }
      for (const entry of bar.unassignedLayoutEntries(region)) {
        const id = bar.entryId(entry)
        // A single provider keeps its group visibility before slot reconciliation.
        foreign.push(bar.widgetAllowsMultiple(id) ? { entry } : { id: "G:" + id })
      }
    }
    result.left.push(...foreign)
    return result
  }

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
    viewport: scroll
    // Compare uncompressed extents, never feed compact geometry back in.
    mini: false
    readonly property bool cramped: top.y + top.layout.normal > root.height / 2 - middle.layout.anchor
      || middle.layout.normal - middle.layout.anchor + bottom.layout.normal + foot > root.height / 2
    readonly property real gapTarget: {
      const { gaps, compactInk } = bottom.layout
      // Leave a rounding margin so an exact fit doesn't enable scrolling.
      const room = lower.height - foot - compactInk - 0.001
      return gaps ? Math.max(0.45, Math.min(0.64, room / gaps)) : 0.64
    }
    function settle() {
      mini = cramped
      compactGapScale = gapTarget
    }
    onGapTargetChanged: Qt.callLater(settle)
    onCrampedChanged: Qt.callLater(settle)
  }

  Item {
    anchors.fill: parent
    Flickable {
      id: scroll
      width: parent.width
      height: Math.max(0, middle.y)
      contentHeight: top.y + top.height
      interactive: contentHeight > height
      clip: interactive
      boundsBehavior: Flickable.StopAtBounds
      Light.Block {
        id: top
        bar: root.bar
        marks: root.signTokens
        screenName: root.screenName
        entries: root.blocks.left
        width: root.width
        y: marks.start - marks.startAbove
      }
    }
    Light.Block {
      id: middle
      bar: root.bar
      screenName: root.screenName
      entries: root.blocks.center
      width: parent.width
      marks: root.signTokens
      y: parent.height / 2 - pivot
    }
    Flickable {
      id: lower
      width: parent.width
      y: middle.y + middle.height
      height: Math.max(0, parent.height - y)
      contentHeight: Math.max(height, bottom.height + marks.foot)
      interactive: contentHeight > height
      clip: interactive
      boundsBehavior: Flickable.StopAtBounds
      readonly property real end: contentHeight - height
      onEndChanged: contentY = end
      Light.Block {
        id: bottom
        viewport: lower
        bar: root.bar
        marks: root.signTokens
        screenName: root.screenName
        entries: root.blocks.right
        width: root.width
        y: lower.contentHeight - marks.foot - height
      }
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
