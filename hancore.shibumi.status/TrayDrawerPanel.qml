pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons as Commons
import qs.Ui as Ui
import "../hancore.shibumi.state/lib/presentation" as Presentation

ShibumiPanel {
  id: panel

  required property var ownerWidget
  required property var trayBackend
  readonly property var barWidgets: ownerWidget.trayBarWidgets || []
  readonly property var barWidgetRows: widgetRows
  readonly property bool side: !!ownerWidget.light
  readonly property var drawerItems: ownerWidget.light ? ownerWidget.sideTray : trayBackend
    && Array.isArray(trayBackend.drawerItems) ? trayBackend.drawerItems : []
  readonly property int attentionCount: drawerItems.filter(itemNeedsAttention).length
  readonly property string family: bar ? bar.fontFamily : Commons.Style.font.family
  readonly property int rowCount: drawerItems.length + barWidgets.length
  property int cursorIndex: 0

  owner: ownerWidget
  open: ownerWidget.trayDrawerOpen
  focusTarget: keyCatcher
  padding: 12
  contentWidth: fittedContentWidth(328)
  contentHeight: fittedContentHeight(contentColumn.implicitHeight)

  function closePanel() { ownerWidget.closeTrayDrawer() }

  function itemName(item) {
    if (!item) return "Tray App"
    const title = String(item.title || "").trim()
    if (title !== "") return title
    const tooltipTitle = String(item.tooltipTitle || "").trim()
    if (tooltipTitle !== "") return tooltipTitle
    let fallback = String(item.id || "").trim()
    const slash = fallback.lastIndexOf("/")
    if (slash >= 0 && slash < fallback.length - 1)
      fallback = fallback.substring(slash + 1)
    fallback = fallback.replace(/^org\.(kde|ayatana|freedesktop)\./i, "")
      .replace(/[_-]+/g, " ")
    return fallback !== "" ? fallback : "Tray App"
  }

  function itemDescription(item, displayName) {
    if (!item) return ""
    const description = String(item.tooltipDescription || "").trim()
    const tooltipTitle = String(item.tooltipTitle || "").trim()
    const name = String(displayName || "").trim().toLowerCase()
    if (description !== "" && description.toLowerCase() !== name)
      return description
    if (tooltipTitle !== "" && tooltipTitle.toLowerCase() !== name)
      return tooltipTitle
    return ""
  }

  function itemNeedsAttention(item) {
    return ownerWidget.needsAttention(item)
  }

  function togglePin(item) {
    const id = item ? String(item.id || "") : ""
    if (!id || !trayBackend || typeof trayBackend.togglePin !== "function")
      return false
    trayBackend.togglePin(id)
    return true
  }

  function openAppMenu(item, anchor) {
    if (!item || !anchor) return false
    if (ownerWidget && typeof ownerWidget.openTrayAppMenu === "function"
        && ownerWidget.openTrayAppMenu(item, anchor)) return true
    if (!trayBackend || typeof trayBackend.openTrayMenu !== "function")
      return false
    trayBackend.openTrayMenu(item, anchor, {x: anchor.width / 2, y: anchor.height / 2})
    return true
  }

  function activateApp(item) {
    if (!item || typeof item.activate !== "function") return false
    closePanel()
    Qt.callLater(function() { item.activate() })
    return true
  }

  function selectedRow() {
    return cursorIndex < appRows.count ? appRows.itemAt(cursorIndex)
      : widgetRows.itemAt(cursorIndex - appRows.count)
  }

  function moveCursor(delta) {
    if (!rowCount) return
    cursorIndex = (cursorIndex + delta + rowCount) % rowCount
    const row = selectedRow()
    if (!row) return
    scroll.contentY = Math.max(0, Math.min(row.y,
      Math.max(scroll.contentY, row.y + row.height - scroll.height)))
  }

  onOpenChanged: if (open) { cursorIndex = 0; scroll.contentY = 0 }
  onRowCountChanged: {
    if (open && !rowCount) closePanel()
    else if (cursorIndex >= rowCount) cursorIndex = Math.max(0, rowCount - 1)
  }

  Ui.PanelKeyCatcher {
    Keys.forwardTo: [panel.activationFilter]
    id: keyCatcher
    anchors.fill: parent
    onCloseRequested: panel.closePanel()
    onTabRequested: direction => panel.ownerWidget.switchPanel(direction)
    onMoveRequested: (dx, dy) => { if (dy) panel.moveCursor(dy) }
    onActivateRequested: panel.selectedRow()?.clicked()
    onTextKey: text => {
      const row = appRows.itemAt(panel.cursorIndex)
      if (!row) return
      if (text.toLowerCase() === "p") panel.togglePin(row.modelData)
      if (text.toLowerCase() === "m") row.showMenu()
    }

    Item {
      id: contentColumn
      anchors.fill: parent
      implicitHeight: scroll.y + Math.min(trayRows.implicitHeight, 320)
      Presentation.PanelHead {
        id: head
        x: gutter; width: parent.width - 2 * x
        panel: panel; icon: "apps"; title: "Tray"
        value: panel.side ? '' : String(panel.drawerItems.length)
        status: panel.side ? panel.ownerWidget.traySummary : value + (value === "1" ? " app" : " apps") + (panel.attentionCount
          ? " · " + panel.attentionCount + (panel.attentionCount === 1 ? " needs" : " need") + " attention" : "")
      }
      Rectangle { x: head.x; y: head.height + 8; width: head.width; height: 1; color: panel.dividerColor }
      Flickable {
        id: scroll
        y: head.height + 17; width: parent.width; height: Math.max(0, parent.height - y)
        contentHeight: trayRows.implicitHeight
        clip: true; interactive: contentHeight > height; boundsBehavior: Flickable.StopAtBounds
        Column {
          id: trayRows
          width: scroll.width; spacing: 4
          Repeater {
            id: appRows
            model: panel.drawerItems
            delegate: DrawerRow {
              id: appRow
              readonly property bool attention: panel.itemNeedsAttention(modelData)
              text: panel.itemName(modelData)
              description: panel.itemDescription(modelData, text)
              trailing: buttons; hasActions: true
              function showMenu() { menuButton.activate() }
              onClicked: {
                if (modelData.onlyMenu && menuButton.enabled) showMenu()
                else panel.activateApp(modelData)
              }
              Image {
                id: appIcon
                x: head.gutter; anchors.verticalCenter: parent.verticalCenter
                source: String(appRow.modelData.icon || "")
                width: 16; height: 16; sourceSize: Qt.size(16, 16); fillMode: Image.PreserveAspectFit
              }
              Presentation.PanelGlyph {
                visible: appIcon.status !== Image.Ready
                x: head.gutter; width: head.slot; height: parent.height
                text: "apps"; color: panel.controlForeground
              }
              Rectangle {
                visible: appRow.attention
                x: appIcon.x + appIcon.width - 4; y: appIcon.y - 3
                width: 8; height: 8; radius: 4; color: panel.controlAccent
                border.width: 1; border.color: panel.renderedSurfaceColor
              }
              Row {
                id: buttons
                anchors.right: parent.right; anchors.rightMargin: head.gutter
                anchors.verticalCenter: parent.verticalCenter; spacing: 8
                Presentation.PanelAction {
                  panel: panel; icon: "push_pin"
                  label: panel.ownerWidget.light && panel.trayBackend?.pinnedItems?.includes(appRow.modelData) ? "Unpin" : "Pin"
                  enabled: !!appRow.modelData.id
                  onClicked: panel.togglePin(appRow.modelData)
                }
                Presentation.PanelAction {
                  id: menuButton
                  panel: panel; label: enabled ? "App menu" : "No menu"; icon: "menu"
                  enabled: !!(appRow.modelData.hasMenu || appRow.modelData.menu)
                  onClicked: panel.openAppMenu(appRow.modelData, menuButton)
                }
              }
              Presentation.ShibumiPanelToolTip {
                panel: panel; visible: appRow.containsMouse
                text: [appRow.text, appRow.description, appRow.attention ? "Needs attention" : ""].filter(Boolean).join("\n")
                Component.onCompleted: contentItem.textFormat = Text.PlainText
              }
            }
          }
          Rectangle {
            visible: appRows.count && widgetRows.count
            x: head.gutter; width: parent.width - 2 * x; height: 1; color: panel.dividerColor
          }
          Presentation.PanelHeading {
            visible: widgetRows.count > 0
            x: head.gutter - head.bearing; text: panel.side ? 'PLUGINS' : 'BAR WIDGETS'; color: panel.controlMutedHigh
            font.family: panel.family; font.pixelSize: Commons.Style.font.caption
          }
          Repeater {
            id: widgetRows
            model: panel.barWidgets
            delegate: DrawerRow {
              id: widget
              plugin: panel.side ? modelData : null
              readonly property var slot: plugin?.slot ?? null
              // Only the docked slot has a visible parent; parking stays hidden.
              enabled: !plugin || !!slot?.activeItem?.visible
              opacity: enabled ? 1 : panel.labelOpacity(.45)
              readonly property bool small: enabled && !!slot?.activeItem && slot.width > 0 && slot.width <= 26
              offset: appRows.count; text: modelData.displayName
              trailing: !small && dock.width ? dock : arrow
              onClicked: {
                if (!enabled) return
                if (plugin) return plugin.openPanel()
                const target = modelData
                panel.closePanel()
                Qt.callLater(target.openPanel)
              }
              Item {
                id: dock
                width: widget.slot ? widget.slot.width * widget.slot.scale : 0
                height: widget.slot ? widget.slot.height * widget.slot.scale : 0
                x: widget.small ? head.gutter + (head.slot - width) / 2 : arrow.x - width - (arrow.visible ? 6 : 0)
                y: (parent.height - height) / 2
                clip: true
                Binding {
                  when: panel.side; target: panel.side ? widget.modelData : null
                  property: 'dock'; value: dock
                }
              }
              Presentation.PanelGlyph {
                visible: !widget.small
                x: head.gutter; width: head.slot; height: parent.height
                text: panel.side && !widget.slot?.activeItem ? '\uf12e' : widget.modelData.widgetMetadata?.iconText || "\uf12e"
                font.family: panel.family; font.pixelSize: Commons.Style.font.iconLarge
                color: panel.controlForeground
              }
              Presentation.PanelGlyph {
                id: arrow
                anchors.right: parent.right; anchors.rightMargin: head.gutter
                visible: !panel.side || (widget.enabled && widget.modelData.hasPanel)
                width: visible ? head.slot : 0; height: parent.height; inkAlignment: Text.AlignRight
                text: "chevron_right"; font.pixelSize: Commons.Style.font.display; color: panel.controlMutedHigh
              }
            }
          }
        }
      }
    }
  }

  component DrawerRow: Rectangle {
    id: row
    required property var modelData
    required property int index
    required property string text
    required property Item trailing
    property string description: ""
    property int offset: 0
    property bool hasActions: false
    property var plugin: null
    readonly property bool selected: panel.cursorIndex === index + offset
    readonly property alias containsMouse: mouse.containsMouse
    signal clicked()
    width: trayRows.width
    height: Commons.Style.space(description ? 40 : 32) + (nameLabel.lineCount > 1 ? nameLabel.lineHeight : 0)
    radius: panel.controlRadius
    color: selected ? panel.controlActiveFillColor : containsMouse ? panel.controlHoverFillColor : "transparent"
    border.width: selected ? panel.controlBorderWidth : 0; border.color: panel.controlAccent
    MouseArea {
      id: mouse
      width: row.hasActions ? row.trailing.x : row.width; height: parent.height
      hoverEnabled: true; cursorShape: Qt.PointingHandCursor
      onPositionChanged: panel.cursorIndex = row.index + row.offset
      onClicked: event => row.plugin ? row.plugin.openPanel(event) : row.clicked()
    }
    Column {
      x: head.gutter + head.textX; width: Math.max(0, row.trailing.x - x - 6)
      anchors.verticalCenter: parent.verticalCenter; spacing: 1
      Text {
        id: nameLabel
        width: parent.width; height: implicitHeight > 1.5 * lineHeight ? 2 * lineHeight : lineHeight
        lineHeightMode: Text.FixedHeight; lineHeight: Commons.Style.space(15)
        text: row.text; color: panel.controlForeground; font.family: panel.family
        font.pixelSize: Commons.Style.font.body; verticalAlignment: Text.AlignVCenter
        textFormat: Text.PlainText; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
      }
      Text {
        visible: !!row.description
        width: parent.width; height: Commons.Style.space(13); lineHeightMode: Text.FixedHeight; lineHeight: height
        text: row.description; color: panel.controlMutedHigh; font.family: panel.family
        font.pixelSize: Commons.Style.font.caption; verticalAlignment: Text.AlignVCenter
        textFormat: Text.PlainText; maximumLineCount: 1; elide: Text.ElideRight
      }
    }
  }
}
