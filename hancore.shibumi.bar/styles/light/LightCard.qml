pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Commons as Commons

Item {
  id: card
  required property var host
  required property int inset
  property var panel: null
  readonly property bool sheet: host.tokens.strips
  readonly property real holeY: Math.max(14, Math.min(height - 14, bounds.x - y))
  property real unfold: 0
  property real reveal: 0
  function duration(ms) { return Commons.Style.duration?.(ms) ?? ms }
  // Direct opens also spend a frame mapping the input surface and settling
  // the loaded content. A tag or a previous card is already on screen.
  property bool direct: false
  readonly property int growth: duration(direct ? 230 : 260)
  readonly property alias clipItem: crop
  // Store the lit centre with the other three moving dimensions. Retain the
  // last painted target across Loader teardown, even within a switch.
  property rect bounds
  readonly property rect destination: panel ? Qt.rect(host.center(panel.anchorItem),
    panel.cardOrigin.y, panel.contentWidth + host.tokens.bindingSpace, panel.contentHeight) : Qt.rect(0, 0, 0, 0)
  // Coalesce the Loader's initial implicit-size changes before growing.
  onDestinationChanged: if (panel) Qt.callLater(aim)
  function aim() { if (panel) bounds = destination }
  // Widget Loaders destroy their content synchronously. Keep the rectangle
  // for a same-turn handoff, but never paint the plate without its content.
  property bool retiring: false
  property bool switching: false
  // Create the Light materials on first use, then reuse them between opens.
  property bool used: false
  function present(p, item) {
    used = true
    switching = retiring || !!panel
    direct = !switching && !opacity
    if (direct) {
      unfold = 0
      const y = host.center(p.anchorItem)
      bounds = Qt.rect(y, y - 17, 40, 34)
    }
    panel = p
    item.parent = content
    if (p.activationFilter) p.activationFilter.parent = item
    fade.stop()
    reveal = switching ? 1 : 0
    if (!switching) fade.start()
    unfold = 1
    opacity = 1
    retiring = false
  }
  function retire(p) {
    if (p !== panel) return
    retiring = true
    panel = null
    // Do not unmap and rebuild the overlay between two synchronous owners.
    Qt.callLater(finishClose)
  }
  function finishClose() {
    if (!retiring) return
    opacity = 0
    retiring = false
  }
  readonly property real mixIn: switching ? 1 : panel ? Math.min(1, Math.max(0, (width / panel.contentWidth - 0.5) / 0.4)) : 0
  opacity: 0
  visible: !retiring && opacity > 0
  x: host.onRight ? (host.screen?.width ?? 0) - inset - width : inset
  y: bounds.y
  width: bounds.width
  height: bounds.height
  Behavior on bounds {
    enabled: !!card.panel || card.opacity > 0
    PropertyAnimation {
      duration: card.growth
      easing.type: Easing.BezierSpline
      easing.bezierCurve: [0.37,0.02, 0.46,0.85, 0.80,0.99, 0.86,1.02, 0.94,1.005, 1,1]
    }
  }
  Behavior on opacity {
    enabled: !card.retiring
    NumberAnimation { duration: card.duration(140); easing.type: Easing.OutCubic }
  }
  Behavior on unfold {
    enabled: !!card.panel || card.opacity > 0
    NumberAnimation { duration: card.growth; easing.type: Easing.OutCubic }
  }
  NumberAnimation { id: fade; target: card; property: 'reveal'; to: 1; duration: card.duration(170); easing.type: Easing.OutCubic }
  // Scissor the blur to four non-overlapping strips. The opaque plate
  // covers the rest, including on the largest (settings) surface.
  Repeater {
    model: card.used && !card.sheet && card.host.tokens.castShadow ? 4 : 0
    delegate: Item {
      required property int index
      clip: true
      x: index === 1 ? card.width - 5 : -24
      y: index === 3 ? card.height - 5 : index === 2 ? -24 : 5
      width: index < 2 ? 29 : card.width + 48
      height: index < 2 ? Math.max(0, card.height - 10) : 29
      RectangularShadow {
        x: -parent.x; y: -parent.y; width: card.width; height: card.height
        radius: fill.radius; offset: Qt.vector2d(0, 2 + card.unfold)
        blur: 10 + 7 * card.unfold; color: card.host.tokens.shade
      }
    }
  }
  readonly property real corner: sheet ? 2 : fill.radius
  component Stock: ShaderEffect {
    readonly property var tokens: card.host.tokens
    property vector4d bounds: Qt.vector4d(width, height, 20, card.height)
    property vector4d edge: Qt.vector4d(card.host.onRight ? 1 : -1, tokens.dark ? .07 : .5,
      tokens.pillBorderWidth, tokens.castShadow ? .4 : 0)
    readonly property vector4d thread: Qt.vector4d(-card.width / 2, card.holeY, tokens.sheetHalf, 0)
    property color paper: tokens.cardFill
    property color border: tokens.panelBorder
    readonly property color cord: tokens.cord
    fragmentShader: Qt.resolvedUrl('sheet.frag.qsb')
  }
  Loader {
    active: card.sheet && card.visible
    anchors.fill: parent
    anchors.margins: -20
    sourceComponent: Stock {}
  }
  Rectangle {
    id: fill
    visible: !card.sheet
    anchors.fill: parent
    radius: 8 + 6 * card.unfold
    color: card.host.tokens.cardFill
    border.width: card.host.tokens.panelBorderWidth
    border.color: card.host.tokens.panelBorder
  }
  // Paint only the marked band, using the card's live outline as it grows.
  property vector2d choice: Qt.vector2d(0, 0)
  Loader {
    id: band
    active: card.choice.y > card.choice.x
    visible: active; clip: true
    x: 1; y: Math.max(1, card.choice.x)
    width: active ? card.width - 2 : 0
    height: active ? Math.max(0, Math.min(card.height - 1, card.choice.y) - y) : 0
    sourceComponent: card.sheet ? paperMark : lightMark
  }
  Component {
    id: lightMark
    Item {
      Rectangle {
        y: 1 - band.y; width: parent.width; height: card.height - 2
        radius: card.corner - 1; color: card.host.tokens.track
      }
    }
  }
  Component {
    id: paperMark
    // Reuse the grain, hole and strand at their original coordinates. A
    // transparent one-pixel rim leaves the binding and border untouched.
    Stock {
      bounds: Qt.vector4d(width, height, -band.y, card.height)
      edge: Qt.vector4d(card.host.onRight ? 1 : -1, 0, 1, 0)
      paper: tokens.track; border: 'transparent'
    }
  }
  Item {
    id: crop
    anchors.fill: parent
    clip: true
    Item {
      id: content
      // During a switch the new content travels with the moving clip.
      x: {
        if (!card.panel) return -card.x
        if (!card.sheet) return card.switching ? -card.panel.cardOrigin.x : -card.x
        // The panel keeps its original width. Make room only at the binding.
        const shift = card.host.onRight ? card.width - card.panel.contentWidth : card.host.tokens.bindingSpace
        return shift - card.panel.cardOrigin.x
      }
      y: card.switching && card.panel ? -card.panel.cardOrigin.y : -card.y
      opacity: card.mixIn * card.reveal
    }
  }
  ShaderEffect {
    visible: !card.sheet && height >= 60
    opacity: card.unfold
    width: Math.min(34, card.width / 2); height: card.height
    x: card.host.onRight ? card.width - width : 0
    readonly property vector4d box: Qt.vector4d(width, height, fill.radius, card.host.onRight ? 1 : 0)
    readonly property color ink: Commons.Util.alpha(card.host.tokens.hot, .6)
    fragmentShader: Qt.resolvedUrl('rim.frag.qsb')
  }
}
