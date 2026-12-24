pragma ComponentBehavior: Bound

import QtQuick
import "." as Light

Rectangle {
  id: root

  required property var bar
  required property var paletteTokens
  property var layoutSession: null
  property string screenName: ""

  color: paletteTokens.plate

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

  readonly property alias signTokens: marks
  Light.SignTokens {
    id: marks
    palette: root.paletteTokens
    viewport: scroll
    // Compare uncompressed extents, never feed compact geometry back in.
    // Cap the temporary vertical stack at the prototype bottom budget.
    mini: false
    readonly property bool cramped: top.y + top.layout.normal > root.height / 2 - middle.layout.anchor
      || middle.layout.normal - middle.layout.anchor + Math.min(380, bottom.height + 12) > root.height / 2
    function settle() { mini = cramped }
    onCrampedChanged: Qt.callLater(settle)
  }

  // Only the bottom still has legacy full-width providers.
  function fit(space, extent) {
    return Math.max(0, Math.min(1, space / Math.max(1, extent)))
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
    Light.Block {
      id: bottom
      bar: root.bar
      marks: root.signTokens
      legacy: true
      screenName: root.screenName
      entries: root.blocks.right
      width: parent.width
      y: parent.height - 12 - height * scale
      scale: root.fit(parent.height - 12 - middle.y - middle.height * middle.scale - gap, height)
    }
  }

  // Edge profile of the prototype's 14px blur, offset two pixels inward.
  Rectangle {
    id: shadow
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
