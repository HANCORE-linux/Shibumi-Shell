pragma ComponentBehavior: Bound

import QtQuick
import "." as Light
import Quickshell
import "Paper.js" as Paper

Item {
  id: root
  required property var bar
  required property var tokens
  property Item anchor
  readonly property var host: anchor?.QsWindow.window
  readonly property var screen: host?.screen
  readonly property int screenWidth: screen?.width ?? 320
  readonly property bool onRight: bar.position === 'right'
  // Keep the drawer window mapped under a native popup for outside clicks and Escape.
  property Item chooser
  readonly property var popup: chooser ?? anchor?.signTokens.plugins.find(p => p.popup?.open)?.popup
  readonly property Item trayAnchor: Item {
    parent: root
    readonly property Item sign: root.anchor?.signTokens.traySign ?? null
    width: root.bar.barSize; height: sign?.height ?? 0
    x: root.onRight ? root.screenWidth - width : 0
    y: { void(root.panel); return sign?.mapToItem(root.anchor, 0, 0).y ?? 0 }
  }
  readonly property bool showing: !!host?.visible && !bar.sessionLocked && !anchor?.signTokens.editing && !anchor?.signTokens.cutting
    && (!!panel || !!popup || plate.opacity > 0 || menu.opacity > 0)
  visible: showing && (!!panel || !host.underFullscreen)
  readonly property alias panel: plate.panel
  readonly property var blurRows: {
    if (!tokens.glass || !showing || !QsWindow.window) return undefined
    const rows = []
    for (const c of [plate, menu]) if (c.visible) {
      if (c.sheet) Paper.blurSheet(rows, c.x + c.width/2, c.y, c.y + c.height, c.width/2)
      else rows.push({x: c.x + 1, y: c.y + 1, width: c.width - 2, height: c.height - 2, radius: c.corner})
    }
    return rows
  }
  onBlurRowsChanged: tokens.updateBlur(QsWindow.window, root, blurRows)
  function present(p, item) {
    bar.hideTooltip(null)
    shown = false
    if (p.companionOf) menu.present(p, item)
    else plate.present(p, item)
  }
  function retire(p) {
    if (p === menu.panel) plate.panel?.focusTarget?.forceActiveFocus()
    menu.retire(p)
    plate.retire(p)
  }

  function neighbour(slots, owner, direction) {
    const order = []
    for (const slot of slots) {
      const w = slot.activeItem
      if (!w.visible || !w.height || w.networkReady === false) continue
      const pos = w.mapToItem(anchor, 0, 0)
      order.push({ w, pos })
    }
    order.sort((a,b) => a.pos.y - b.pos.y || a.pos.x - b.pos.x)
    const panels = []
    for (const { w } of order) {
      if (w.updatePresented) panels.push(w.updateWidget)
      if (w.showWeather) panels.push(w.weatherWidget)
      if (w.notificationPresented !== false) panels.push(w)
      if (w.trayPresented) panels.push(w.openTrayDrawer)
    }
    const tray = panels.find(p => p.trayBarWidgets?.some(entry => entry.widget === owner))
    const index = panels.indexOf(tray?.openTrayDrawer ?? (owner.trayDrawerOpen ? owner.openTrayDrawer : owner))
    if (index < 0 || panels.length < 2) return false
    const next = panels[(index + (direction < 0 ? -1 : 1) + panels.length) % panels.length]
    if (typeof next === 'function') next()
    else next.open()
    return true
  }

  function provider(item) {
    for (let p = item; p; p = p.parent) if (p.lightTag || p.lightY) return p
    return item
  }
  function center(item) {
    const p = provider(item)
    if (!p?.parent || ('sign' in p && !p.sign)) return 0
    return p.mapToItem(anchor, 0, p.lightY?.() ?? p.height / 2).y
  }
  readonly property Item target: chooser ? chooser.owner : !panel && !anchor?.signTokens.editing && !anchor?.signTokens.opened && bar.tooltipShown
    && bar.targetBelongsToWindow(bar.tooltipTarget, host)
    ? bar.tooltipTarget : null
  readonly property var offer: target ? { rows: rowsFor(provider(target)), y: center(target) } : null
  function rowsFor(p) {
    const cell = p.sign
    const rows = []
    if (cell?.place && cell.lightRow === anchor.signTokens.hardware) {
      for (const peer of cell.place.peers) {
        const [icon, name, value] = peer.widget.lightTag()
        rows.push([icon, name, value, true])
      }
    } else {
      const [icon, name, value, ...detail] = p.lightTag?.() ?? [0, bar.tooltipText]
      rows.push([icon, name, value, true])
      for (const text of detail.slice(0, 5)) if (text) rows.push([0, text, '', false])
    }
    return rows
  }
  property Item mark
  property var rows: []
  property bool shown: false
  onOfferChanged: Qt.callLater(updateTag)
  function updateTag() {
    if (panel) return
    if (offer) {
      mark = provider(target)?.tagIcon ?? null
      rows = offer.rows
      const signY = offer.y
      tag.forceLayout()
      plate.direct = false
      plate.unfold = 0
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
    inset: root.tokens.cardInset
    // Row coordinates travel with the centred tag as the card grows.
    property Item picked
    choice: {
      if (!root.chooser || !picked?.parent) return Qt.vector2d(0, 0)
      const top = tag.y + picked.parent.y + picked.y
      return Qt.vector2d(top, top + picked.height)
    }
    Column {
      id: tag
      parent: plate.clipItem
      opacity: plate.panel ? (1 - plate.mixIn) * (1 - plate.unfold)
        : root.shown || !plate.unfold ? 1 : 0
      x: root.onRight ? parent.width - width : 0
      y: (parent.height - height) / 2
      topPadding: plate.sheet ? 5 : 6; bottomPadding: topPadding
      width: Math.max(148, implicitWidth)
      Repeater {
        model: root.rows.length
        delegate: Item {
          id: line
          required property int index
          readonly property var row: root.rows[index] ?? []
          readonly property bool hot: !!row[3]
          readonly property var highlight: root.chooser && plate.picked?.parent === line ? root.tokens.tag : null
          readonly property int leading: !plate.sheet ? 12 : root.onRight ? 12 : 21
          readonly property int trailing: plate.sheet && root.onRight ? 21 : 12
          readonly property int inset: leading + (!row[0] && hot ? 0 : 23)
          width: Math.min(root.screenWidth - 70, inset + label.implicitWidth + value.implicitWidth + (value.text ? 18 : 0) + trailing)
          height: Math.max(root.chooser ? 32 : 19, label.implicitHeight, value.implicitHeight)
          MouseArea {
            enabled: !!root.chooser
            width: tag.width
            y: line.index ? 0 : -tag.topPadding
            height: line.height - y + (line.index === root.rows.length - 1 ? tag.bottomPadding : 0)
            hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onEntered: plate.picked = this
            onExited: if (plate.picked === this) plate.picked = null
            onClicked: {
              const w = root.chooser.owner.sign.place.peers[line.index].widget
              root.chooser.close()
              w.open()
            }
          }
          component Caption: Text {
            font.family: root.bar.fontFamily
            font.pointSize: 12.5 * 72 / 96
            textFormat: Text.PlainText
            color: line.hot ? line.highlight?.markedInk ?? root.tokens.ink : root.tokens.dim
            anchors.verticalCenter: parent.verticalCenter
            wrapMode: Text.Wrap
            maximumLineCount: 3
            elide: Text.ElideRight
          }
          Caption {
            x: line.leading - 4; width: 19; horizontalAlignment: Text.AlignHCenter
            font.pointSize: 12
            color: line.hot ? line.highlight?.markedSign ?? root.tokens.tag?.sign ?? root.tokens.accent : root.tokens.dim
            text: line.row[0] && !picture.visible ? String.fromCodePoint(line.row[0]) : ''
            Canvas {
              id: picture
              visible: !line.index && !!root.mark && tag.opacity > 0
              anchors.centerIn: parent
              width: 72; height: width
              scale: .4
              readonly property var ink: visible ? [root.mark?.drawing, parent.color] : null
              onInkChanged: if (ink) requestPaint()
              onPaint: if (visible) root.mark?.draw(getContext('2d'), parent.color)
            }
          }
          Caption {
            id: label
            x: line.inset
            // Measure against this row, not the previous tag's width.
            width: line.width - x - line.trailing - (value.text ? 18 + value.width : 0)
            text: line.row[1] || ''
          }
          Caption {
            id: value
            x: tag.width - line.trailing - width
            width: Math.min(implicitWidth, (root.screenWidth - 140) / 2)
            text: line.row[2] || ''
            font.weight: Font.DemiBold
          }
        }
      }
    }
  }
  Light.LightCard {
    id: menu
    host: root
    inset: plate.inset + (plate.panel?.contentWidth ?? plate.width) + root.tokens.bindingSpace + 10
  }
}
