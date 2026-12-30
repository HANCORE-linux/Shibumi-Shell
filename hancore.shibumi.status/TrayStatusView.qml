pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons as Commons
import "../hancore.shibumi.state/lib/presentation" as Presentation

Item {
  id: root

  required property var bar
  property var trayBackend: null
  property int barWidgetCount: 0
  readonly property bool hasDrawer: drawerCount > 0 || barWidgetCount > 0
  property color contentColor: bar
    ? bar.foreground : Commons.Color.foreground
  readonly property color drawerIconColor: moreIcon.color
  readonly property real drawerSlack: (drawerToggle.width - moreIcon.inkWidth) / 2
  readonly property rect drawerInk: moreIcon.mapToItem(root, moreIcon.symbolInk)
  readonly property var pinnedItems: trayBackend
    && Array.isArray(trayBackend.pinnedItems) ? trayBackend.pinnedItems : []
  readonly property int drawerCount: trayBackend
    && trayBackend.drawerCount !== undefined
    ? Math.max(0, Number(trayBackend.drawerCount) || 0) : 0
  readonly property int pinnedCount: pinnedItems.length
  readonly property int totalCount: pinnedItems.length + drawerCount
  readonly property string drawerTooltipText: totalCount
    + (totalCount === 1 ? " app" : " apps")
    + (drawerCount > 0 ? " \u00b7 " + drawerCount + " hidden" : "")
  readonly property bool presented: pinnedItems.length > 0 || hasDrawer
  readonly property int visibleItemCount: pinnedCount + (hasDrawer ? 1 : 0)
  readonly property real itemGap: Commons.Style.space(2)
  readonly property real pinnedIconHorizontalOffset: Commons.Style.space(1)
  signal drawerRequested()

  visible: presented
  implicitWidth: presented
    ? pinnedCount * Commons.Style.space(18)
      + (hasDrawer ? Commons.Style.space(22) : 0)
      + Math.max(0, visibleItemCount - 1) * itemGap
    : 0
  implicitHeight: bar ? bar.barSize : Commons.Style.space(35)
  width: implicitWidth
  height: implicitHeight

  function itemId(item) {
    return item ? String(item.id || "") : ""
  }

  function tooltip(item) {
    if (!item) return "Tray application"
    if (trayBackend && typeof trayBackend.trayTooltip === "function")
      return String(trayBackend.trayTooltip(item) || "Tray application")
    return String(item.tooltipTitle || item.title || item.id || "Tray application")
  }

  function openMenu(item, anchor, mouse) {
    if (!trayBackend || typeof trayBackend.openTrayMenu !== "function") return false
    trayBackend.openTrayMenu(item, anchor, mouse)
    return true
  }

  function togglePin(item) {
    const id = itemId(item)
    if (!id || !trayBackend || typeof trayBackend.togglePin !== "function")
      return false
    trayBackend.togglePin(id)
    return true
  }

  Row {
    id: trayRow
    anchors.centerIn: parent
    spacing: root.itemGap

    Repeater {
      model: root.pinnedItems

      delegate: Item {
        id: trayDelegate
        required property var modelData

        implicitWidth: Commons.Style.space(18)
        implicitHeight: root.implicitHeight
        width: implicitWidth
        height: implicitHeight

        Component.onCompleted: if (root.bar) root.bar.registerClickTarget(trayMouse)
        Component.onDestruction: {
          if (root.bar) root.bar.unregisterClickTarget(trayMouse)
        }

        Item {
          id: trayIconSlot
          anchors.centerIn: parent
          anchors.horizontalCenterOffset: root.pinnedIconHorizontalOffset
          width: Commons.Style.space(14)
          height: Commons.Style.space(14)

          Presentation.BarInk { id: iconPlacement; target: trayIconSlot }
          Image {
            id: trayIcon
            source: String(trayDelegate.modelData.icon || "")
            sourceSize: Qt.size(Math.round(parent.width * iconPlacement.dpr),
              Math.round(parent.height * iconPlacement.dpr))
            width: sourceSize.width / iconPlacement.dpr
            height: sourceSize.height / iconPlacement.dpr
            x: iconPlacement.snapX((parent.width - width) / 2)
            y: iconPlacement.rectangleY(height)
            fillMode: Image.PreserveAspectFit
            smooth: true
            mipmap: true
          }

          Presentation.BarGlyph {
            visible: trayIcon.status !== Image.Ready
            anchors.fill: parent
            text: "󰀻"
            font.family: Commons.Style.font.family
            color: root.contentColor
          }
        }

        Presentation.BarMouseArea {
          bar: root.bar
          id: trayMouse
          anchors.fill: parent
          anchors.leftMargin: root.bar && root.bar.visualTokens && root.bar.visualTokens.inkSpacing
            ? Math.min(0, parent.width - 21) / 2 : 0
          anchors.rightMargin: anchors.leftMargin
          acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onEntered: if (root.bar)
            root.bar.showTooltip(trayDelegate, root.tooltip(trayDelegate.modelData))
          onExited: if (root.bar) root.bar.hideTooltip(trayDelegate)
          onActivated: function(mouse) {
            if (root.bar) root.bar.hideTooltip(trayDelegate)
            if (mouse.button === Qt.RightButton) {
              root.togglePin(trayDelegate.modelData)
            } else if (mouse.button === Qt.MiddleButton
                || trayDelegate.modelData.onlyMenu === true) {
              root.openMenu(trayDelegate.modelData, trayDelegate, mouse)
            } else if (typeof trayDelegate.modelData.activate === "function") {
              trayDelegate.modelData.activate()
            }
          }
          onWheel: function(wheel) {
            if (typeof trayDelegate.modelData.scroll === "function")
              trayDelegate.modelData.scroll(wheel.angleDelta.y, false)
          }
        }

        readonly property bool tooltipHovered: visible && trayMouse.containsMouse
      }
    }

    Item {
      id: drawerToggle
      property bool registered: false
      visible: root.hasDrawer
      implicitWidth: visible ? Commons.Style.space(22) : 0
      implicitHeight: root.implicitHeight
      width: implicitWidth
      height: implicitHeight

      function syncRegistration() {
        if (!root.bar) return
        if (visible && !registered) {
          root.bar.registerClickTarget(drawerMouse)
          registered = true
        } else if (!visible && registered) {
          root.bar.unregisterClickTarget(drawerMouse)
          registered = false
        }
      }

      onVisibleChanged: syncRegistration()
      Component.onCompleted: syncRegistration()
      Component.onDestruction: {
        if (root.bar && registered) root.bar.unregisterClickTarget(drawerMouse)
      }

      Presentation.BarGlyph {
        id: moreIcon
        optical: !root.bar || !root.bar.vertical
        anchors.centerIn: parent
        text: "\uE5D3"
        font.pixelSize: 16
        color: drawerMouse.containsMouse
          ? root.contentColor
          : Qt.rgba(root.contentColor.r, root.contentColor.g,
            root.contentColor.b, root.contentColor.a * 0.7)

        Behavior on color { enabled: root.bar?.foregroundAnimationEnabled !== false; ColorAnimation { duration: 150 } }
      }

      Presentation.BarMouseArea {
        bar: root.bar
        id: drawerMouse
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: if (root.bar)
          root.bar.showTooltip(drawerToggle, root.drawerTooltipText)
        onExited: if (root.bar) root.bar.hideTooltip(drawerToggle)
        onActivated: function(mouse) {
          if (root.bar) root.bar.hideTooltip(drawerToggle)
          if (mouse.button === Qt.RightButton && root.trayBackend
              && root.trayBackend.managePopupOpen !== undefined) {
            root.trayBackend.managePopupOpen = !root.trayBackend.managePopupOpen
          } else {
            root.drawerRequested()
          }
        }
      }

      readonly property bool tooltipHovered: visible && drawerMouse.containsMouse
    }
  }
}
