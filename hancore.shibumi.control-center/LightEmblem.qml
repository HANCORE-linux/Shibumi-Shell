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
  Presentation.LightText {
    printed: root.m.paper
    visible: root.emblem !== 'shibumi'
    text: root.emblem === 'dragon' ? '竜' : root.owner.iconGlyph(root.emblem)
    font.family: root.emblem !== 'dragon' ? root.owner.iconFont(root.emblem)
      : root.m.paper ? 'Noto Serif CJK JP' : 'Noto Sans CJK JP'
    font.weight: root.m.paper && root.emblem === 'dragon' ? Font.Bold : Font.Medium
    pixels: root.m.startSize * (root.m.paper ? root.m.zoom : 1)
    centerY: root.height / 2 - (root.m.paper ? 1 : 0)
    limit: root.m.logo
    color: root.ink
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
