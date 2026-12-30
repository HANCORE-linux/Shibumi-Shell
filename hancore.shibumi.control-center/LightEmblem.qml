pragma ComponentBehavior: Bound
import QtQuick
import "../hancore.shibumi.state/lib/presentation" as Presentation

Item {
  id: root
  required property var owner
  required property var cell
  required property color ink
  readonly property var m: cell.m
  readonly property string emblem: owner.sideEmblem(m.paper)
  // Whole pixels keep straight strokes sharp but push round signs off the ring's centre.
  readonly property bool round: !m.paper && !['shibumi', 'omarchy', 'dragon'].includes(emblem)
  Presentation.LightText {
    printed: root.m.paper
    visible: root.emblem !== 'shibumi' && !root.round
    text: root.round ? '' : root.emblem === 'dragon' ? '竜' : root.owner.iconGlyph(root.emblem)
    font.family: root.emblem !== 'dragon' ? root.owner.iconFont(root.emblem)
      : root.m.paper ? 'Noto Serif CJK JP' : 'Noto Sans CJK JP'
    font.weight: root.m.paper && root.emblem === 'dragon' ? Font.Bold : Font.Medium
    pixels: root.m.startSize * (root.m.paper ? root.m.zoom : 1)
    centerY: root.height / 2 - (root.m.paper ? 1 : 0)
    limit: root.m.logo
    color: root.ink
  }
  Loader {
    anchors.centerIn: parent
    anchors.alignWhenCentered: false
    // The thin tips lose coverage at the right foot and the top of the drop.
    anchors.horizontalCenterOffset: root.emblem === 'arch' ? .2 : 0
    anchors.verticalCenterOffset: root.emblem === 'hyprland' ? -.2 : 0
    active: root.round
    sourceComponent: Canvas {
      id: art
      // Downsample to an even width so a centred canvas starts on a whole pixel.
      width: 4 * Math.ceil(root.m.logo / 2); height: width; scale: .5
      readonly property int pixels: 2 * root.m.startSize
      readonly property string glyph: root.owner.iconGlyph(root.emblem)
      readonly property string family: root.owner.iconFont(root.emblem)
      readonly property color ink: root.ink
      onGlyphChanged: requestPaint()
      onFamilyChanged: requestPaint()
      onInkChanged: requestPaint()
      Presentation.BarInk { id: grid; target: art; localGrid: true }
      readonly property rect bounds: grid.measure(family, grid.metricScale * pixels, Font.Medium, false, glyph).bounds
      onPaint: {
        const c = getContext('2d'), b = bounds, s = grid.metricScale
        c.reset()
        c.textAlign = 'left'
        c.fillStyle = ink
        c.font = '500 ' + pixels + 'px "' + family + '"'
        c.fillText(glyph, width / 2 - (b.x + b.width / 2) / s, height / 2 - (b.y + b.height / 2) / s)
      }
    }
  }
  Loader {
    anchors.fill: parent
    active: !root.m.paper && root.emblem === 'shibumi'
    sourceComponent: Item {
      Presentation.LightStroke { cell: root.cell; dy: -4.2; pen: 1.7; line: Qt.vector4d(-4.6, 0, 4.6, 0) }
      Presentation.LightStroke { cell: root.cell; pen: 1.7; line: Qt.vector4d(-5.6, 0, 5.6, 0) }
      Presentation.LightStroke { cell: root.cell; dy: 4.2; pen: 1.7; line: Qt.vector4d(-3.4, 0, 3.4, 0) }
    }
  }
}
