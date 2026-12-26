pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Commons as Commons
import qs.Ui as Ui
import "../hancore.shibumi.state/lib/presentation" as Presentation

// V1 tray-menu presentation over Quattro's authoritative SystemTrayItem.menu.
ShibumiPanel {
  id: panel

  required property var ownerWidget
  required property var trayItem

  readonly property var rootMenu: trayItem ? trayItem.menu : null
  property var menuStack: []
  readonly property var currentMenu: menuStack.length > 0
    ? menuStack[menuStack.length - 1] : null
  readonly property var currentMenuChildren: menuStack.length > 1
    ? submenuOpener.children : rootMenuOpener.children
  property real rootMenuImplicitHeight: 0
  readonly property string appName: ownerWidget
    && typeof ownerWidget.trayItemName === "function"
      ? ownerWidget.trayItemName(trayItem) : "App Menu"
  readonly property string family: bar ? bar.fontFamily : Commons.Style.font.family
  readonly property var entries: currentMenuChildren.values
  property var selected: null
  readonly property int cursorIndex: entries.indexOf(selected)

  // Share the drawer's popout owner. A separate owner makes the coordinator
  // close the status group while this menu is still opening.
  owner: ownerWidget
  companionOf: ownerWidget.light ? ownerWidget.trayDrawerItem : null
  open: ownerWidget.trayAppMenuOpen
  focusTarget: keyCatcher
  padding: Commons.Style.space(8)
  contentWidth: fittedContentWidth(Commons.Style.space(220))
  contentHeight: fittedContentHeight(
    Math.max(menuColumn.implicitHeight, rootMenuImplicitHeight))

  function resetMenuStack() {
    rootMenuImplicitHeight = 0
    menuStack = open && rootMenu ? [rootMenu] : []
  }

  function closeMenu() {
    menuStack = []
    ownerWidget.closeTrayAppMenu()
  }

  function pushSubmenu(entry) {
    if (!entry || entry.hasChildren !== true) return false
    menuStack = menuStack.concat([entry])
    updateSubmenu.restart()
    return true
  }

  function popSubmenu() {
    if (menuStack.length <= 1) return false
    const child = currentMenu
    menuStack = menuStack.slice(0, -1)
    selected = child
    return true
  }

  function stripMnemonic(value) {
    return String(value || "").replace(/_([^_])/, "$1")
  }

  function selectable(entry) { return entry && entry.enabled && !entry.isSeparator }

  function activate(entry, submenuOnly) {
    if (!selectable(entry)) return
    if (entry.hasChildren) pushSubmenu(entry)
    else if (!submenuOnly) {
      entry.triggered()
      closeMenu()
    }
  }

  function reveal() {
    const row = rows.itemAt(cursorIndex)
    if (row) scroll.contentY = Math.max(0, Math.min(row.y,
      Math.max(scroll.contentY, row.y + row.height - scroll.height)))
  }

  function moveCursor(delta) {
    const n = entries.length
    const start = cursorIndex < 0 && delta < 0 ? 0 : cursorIndex
    for (let i = 1; i <= n; i++) {
      const entry = entries[(start + delta * i + n) % n]
      if (selectable(entry)) {
        selected = entry
        reveal()
        return
      }
    }
    selected = null
  }

  function ensureSelection() {
    if (cursorIndex < 0 || !selectable(selected)) moveCursor(1)
    else reveal()
  }

  // Coalesce row changes after layout. Both jobs belong to this panel,
  // so unloading the menu also cancels work queued by its delegates.
  property Timer selection: Timer {
    interval: 0
    onTriggered: if (panel.open) panel.ensureSelection()
  }
  property Timer updateSubmenu: Timer {
    interval: 0
    onTriggered: {
      const entry = panel.currentMenu
      if (panel.open && entry && typeof entry.updateLayout === "function") entry.updateLayout()
    }
  }
  onEntriesChanged: if (open) selection.restart()
  onMenuStackChanged: {
    selected = null
    scroll.contentY = 0
    updateSubmenu.stop()
    if (open) selection.restart()
    else selection.stop()
  }
  onOpenChanged: resetMenuStack()
  onRootMenuChanged: resetMenuStack()
  Component.onCompleted: resetMenuStack()

  Item {
    visible: false
    QsMenuOpener {
      // Keep the DBusMenuHandle referenced for the complete panel lifetime.
      // Releasing it while switching to a child destroys that child's tree.
      id: rootMenuOpener
      menu: panel.open ? panel.rootMenu : null
    }
    QsMenuOpener {
      id: submenuOpener
      menu: panel.menuStack.length > 1 ? panel.currentMenu : null
    }
  }

  Ui.PanelKeyCatcher {
    Keys.forwardTo: [panel.activationFilter]
    id: keyCatcher
    anchors.fill: parent
    onCloseRequested: { if (!panel.popSubmenu()) panel.closeMenu() }
    onTabRequested: direction => panel.ownerWidget.switchPanel(direction)
    onMoveRequested: (dx, dy) => {
      if (dy) panel.moveCursor(dy)
      else if (dx < 0) panel.popSubmenu()
      else if (dx > 0) panel.activate(panel.entries[panel.cursorIndex], true)
    }
    onActivateRequested: panel.activate(panel.entries[panel.cursorIndex], false)

    Item {
      id: menuColumn
      anchors.fill: parent
      implicitHeight: scroll.y + Math.min(list.implicitHeight, Commons.Style.space(390))
      onImplicitHeightChanged: {
        if (panel.menuStack.length <= 1)
          panel.rootMenuImplicitHeight = implicitHeight
      }
      Presentation.PanelHead {
        id: head
        panel: panel; singleLine: true; title: panel.appName || "App Menu"
        icon: "apps"
        leading: panel.trayItem?.icon ? appMark : null
        Component {
          id: appMark
          Item {
            Image {
              anchors.verticalCenter: parent.verticalCenter
              source: String(panel.trayItem?.icon || "")
              width: 16; height: 16; sourceSize: Qt.size(16, 16); fillMode: Image.PreserveAspectFit
            }
          }
        }
      }
      Rectangle { y: head.height + 6; width: parent.width; height: 1; color: panel.dividerColor }
      Rectangle {
        id: back
        visible: panel.menuStack.length > 1
        x: -head.gutter; width: parent.width + 2 * head.gutter
        y: head.height + 12; height: visible ? Commons.Style.space(28) + backLabel.extraHeight : 0
        radius: panel.controlRadius
        color: backMouse.containsMouse ? panel.controlHoverFillColor : "transparent"
        Presentation.PanelGlyph {
          x: head.gutter; width: head.slot; height: parent.height; text: "chevron_left"
          font.pixelSize: Commons.Style.font.iconLarge; color: panel.controlMutedHigh
        }
        MenuLabel { id: backLabel; text: panel.stripMnemonic(panel.currentMenu?.text); color: panel.controlMutedHigh }
        Rectangle { x: head.gutter; y: parent.height - 1; width: menuColumn.width; height: 1; color: panel.dividerColor }
        MouseArea {
          id: backMouse
          anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
          onClicked: panel.popSubmenu()
        }
      }
      Flickable {
        id: scroll
        x: back.x; width: back.width
        y: back.y + back.height; height: Math.max(0, parent.height - y)
        contentHeight: list.implicitHeight; clip: true
        interactive: contentHeight > height; boundsBehavior: Flickable.StopAtBounds
        Column {
          id: list
          width: scroll.width
          Repeater {
            id: rows
            model: panel.currentMenuChildren
            delegate: Rectangle {
              id: menuEntry
              required property var modelData
              required property int index
              readonly property bool separator: modelData.isSeparator
              readonly property bool checked: !separator && modelData.checkState === Qt.Checked
              width: list.width
              height: separator ? Commons.Style.space(7) : Commons.Style.space(26) + entryLabel.extraHeight
              radius: panel.controlRadius
              enabled: !!panel.selectable(modelData)
              onEnabledChanged: if (panel.open) panel.selection.restart()
              color: enabled && panel.cursorIndex === index ? panel.controlActiveFillColor : "transparent"
              Rectangle {
                visible: menuEntry.separator; anchors.verticalCenter: parent.verticalCenter
                x: head.gutter; width: menuColumn.width; height: 1; color: panel.dividerColor
              }
              Image {
                visible: !menuEntry.separator
                anchors.verticalCenter: parent.verticalCenter
                source: String(menuEntry.modelData.icon || "")
                x: head.gutter + (menuEntry.checked ? head.textX - width - 2 : 0)
                width: menuEntry.checked ? 12 : 14; height: width
                sourceSize: Qt.size(14, 14); fillMode: Image.PreserveAspectFit
              }
              Loader {
                x: head.gutter; active: menuEntry.checked
                width: head.slot; height: parent.height
                sourceComponent: Presentation.PanelGlyph { text: "check"; color: panel.controlAccent }
              }
              MenuLabel {
                id: entryLabel
                visible: !menuEntry.separator; text: panel.stripMnemonic(menuEntry.modelData.text)
                color: menuEntry.enabled ? panel.controlForeground : Commons.Util.alpha(panel.controlForeground, 0.35)
              }
              Loader {
                active: !menuEntry.separator && menuEntry.modelData.hasChildren
                anchors.right: parent.right; anchors.rightMargin: head.gutter
                width: head.slot; height: parent.height
                sourceComponent: Presentation.PanelGlyph {
                  text: "chevron_right"; inkAlignment: Text.AlignRight; color: panel.controlMutedHigh
                  font.pixelSize: Commons.Style.font.iconLarge
                }
              }
              MouseArea {
                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onPositionChanged: panel.selected = menuEntry.modelData
                onClicked: panel.activate(menuEntry.modelData, false)
              }
            }
          }
        }
      }
    }
  }

  component MenuLabel: Text {
    x: head.gutter + head.textX; width: Math.max(0, menuColumn.width - head.textX - head.slot)
    anchors.verticalCenter: parent.verticalCenter
    font.family: panel.family; font.pixelSize: Commons.Style.font.bodySmall
    readonly property real extraHeight: lineCount > 1 ? Commons.Style.space(15) : 0
    textFormat: Text.PlainText; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
  }
}
