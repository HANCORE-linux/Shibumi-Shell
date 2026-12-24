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

  // Interim fit until the compact signs exist. Scale whole edge blocks,
  // never crop individual rows or let neighbours displace the clock.
  function fit(space, extent) {
    return Math.max(0, Math.min(1, space / Math.max(1, extent)))
  }

  Item {
    anchors.fill: parent
    clip: true
    Light.Block {
      bar: root.bar
      screenName: root.screenName
      entries: root.blocks.left
      width: parent.width
      y: Math.max(14, 32 - firstCenter * scale)
      scale: Math.min(root.fit(middle.y - 32 - gap, height - firstCenter),
        root.fit(middle.y - 14 - gap, height))
    }
    Light.Block {
      id: middle
      bar: root.bar
      screenName: root.screenName
      entries: root.blocks.center
      width: parent.width
      y: parent.height / 2 - pivot * scale
      scale: root.fit(parent.height / 2 - 60, Math.max(pivot, height - pivot))
    }
    Light.Block {
      bar: root.bar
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
