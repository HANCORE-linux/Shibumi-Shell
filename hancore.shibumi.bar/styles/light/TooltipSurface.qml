pragma ComponentBehavior: Bound

import QtQuick
import "." as Light
import Quickshell

Item {
  id: root
  required property var bar
  required property var tokens
  property Item anchor
  readonly property var host: anchor?.QsWindow.window
  readonly property var screen: host?.screen
  readonly property int screenWidth: screen?.width ?? 320
  readonly property bool onRight: bar.position === 'right'
  readonly property bool showing: !!host?.visible && (plate.opacity > 0)
  visible: showing
  function provider(item) {
    for (let p = item; p; p = p.parent) if (p.lightTag || p.lightY) return p
    return item
  }
  function center(item) {
    const p = provider(item), row = p.sign?.lightRow
    return p.mapToItem(anchor, 0, p.lightY?.() ?? (p.height / 2 + (row?.dy ?? 0))).y
  }
  readonly property Item target: bar.tooltipShown && bar.targetBelongsToWindow(bar.tooltipTarget, host)
    ? bar.tooltipTarget : null
  readonly property var offer: target ? { rows: rowsFor(provider(target)), y: center(target) } : null
  function rowsFor(p) {
    const cell = p.sign
    const rows = []
    if (cell?.place && cell.lightRow === anchor.signTokens.hardware) {
      for (const peer of cell.place.peers) {
        const [icon, name, value] = peer.widget.lightTag()
        rows.push([icon, name, value, peer === cell])
      }
    } else {
      const [icon, name, value, ...detail] = p.lightTag?.() ?? [0, bar.tooltipText]
      rows.push([icon, name, value, true])
      for (const text of detail) if (text) rows.push([0, text, '', false])
    }
    return rows
  }
  property var rows: []
  property real signY: 0
  property bool shown: false
  onOfferChanged: Qt.callLater(updateTag)
  function updateTag() {
    if (offer) {
      rows = offer.rows
      signY = offer.y
      tag.forceLayout()
      plate.direct = false
      plate.bounds = Qt.rect(signY, Math.max(10, Math.min(screen.height - 10 - tag.height,
        signY - tag.height / 2)), tag.width, tag.height)
    }
    shown = !!offer
    plate.opacity = shown ? 1 : 0
  }

  onShowingChanged: if (!showing && !shown) rows = []

  Light.LightCard {
    id: plate
    host: root
    inset: root.tokens.bw + 10
    Column {
      id: tag
      parent: plate.clipItem
      x: root.onRight ? parent.width - width : 0
      y: (parent.height - height) / 2
      topPadding: 6; bottomPadding: 6
      width: Math.max(148, implicitWidth)
      Repeater {
        model: root.rows.length
        delegate: Item {
          id: line
          required property int index
          readonly property var row: root.rows[index] ?? []
          readonly property bool hot: !!row[3]
          readonly property int inset: !row[0] && hot ? 12 : 35
          width: Math.min(root.screenWidth - 70, inset + label.implicitWidth + value.implicitWidth + (value.text ? 18 : 0) + 12)
          height: Math.max(19, label.implicitHeight, value.implicitHeight)
          component Caption: Text {
            font.family: root.bar.fontFamily
            font.pointSize: 12.5 * 72 / 96
            textFormat: Text.PlainText
            color: line.hot ? root.tokens.ink : root.tokens.dim
            anchors.verticalCenter: parent.verticalCenter
            wrapMode: Text.Wrap
          }
          Caption {
            x: 8; width: 19; horizontalAlignment: Text.AlignHCenter
            font.pointSize: 12
            color: line.hot ? root.tokens.accent : root.tokens.dim
            text: line.row[0] ? String.fromCodePoint(line.row[0]) : ''
          }
          Caption {
            id: label
            x: line.inset
            // Measure against this row, not the previous tag's width.
            width: line.width - x - 12 - (value.text ? 18 + value.width : 0)
            text: line.row[1] || ''
          }
          Caption {
            id: value
            x: tag.width - 12 - width
            width: Math.min(implicitWidth, (root.screenWidth - 140) / 2)
            text: line.row[2] || ''
            font.weight: Font.DemiBold
          }
        }
      }
    }
  }
}
