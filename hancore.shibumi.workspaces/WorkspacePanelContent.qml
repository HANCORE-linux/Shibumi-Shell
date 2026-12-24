pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Commons as Commons
import qs.Ui as Ui
import "../hancore.shibumi.state/lib/presentation" as Presentation

Item {
  id: root

  required property var controller
  readonly property Item focusTarget: keyCatcher
  readonly property int renderedRowCount: workspaceList.count
  readonly property bool controlsFitWidth: true
  readonly property var bar: controller.bar
  readonly property var workspaceService: controller.workspaceService
  readonly property string family: bar ? bar.fontFamily : Commons.Style.font.family
  readonly property var rows: controller.rows
  readonly property int occupied: rows.filter(r => r.windowCount > 0).length
  readonly property int windows: rows.reduce((sum, r) => sum + r.windowCount, 0)
  readonly property int currentId: rows.find(r => r.focused)?.id || 0
  readonly property int digits: rows.reduce((n, r) => Math.max(n, String(numberFor(r.id)).length), 1)
  readonly property int badgeWidth: Math.max(17, 5 + digits * Commons.Style.font.caption * 0.65)
  implicitHeight: workspaceList.y + Math.max(1, Math.min(8, workspaceList.count)) * 34 - 4

  function numberFor(id) {
    return workspaceService?.perMonitorWorkspaces ? workspaceService.slotOf(id) : id
  }

  function iconFor(name) {
    // Only desktop entries may supply a path. Window classes are untrusted.
    const key = /^[\w.+-]+$/.test(name) ? name : ""
    const entry = key ? DesktopEntries.heuristicLookup(key) : null
    const icon = entry?.icon || ""
    if (icon.startsWith("/")) return "file://" + icon
    for (const candidate of [icon, key, key.toLowerCase()]) {
      if (!candidate) continue
      const source = Quickshell.iconPath(candidate, true)
      if (source) return source
    }
    return Quickshell.iconPath("application-x-executable", true)
  }

  function positionAt(index) {
    if (index >= 0 && index < workspaceList.count)
      workspaceList.positionViewAtIndex(index, ListView.Contain)
  }

  Ui.PanelKeyCatcher {
    Keys.forwardTo: root.controller.activationFilter ? [root.controller.activationFilter] : []
    id: keyCatcher
    anchors.fill: parent
    onMoveRequested: function(_dx, dy) {
      if (dy !== 0) root.controller.moveCursor(dy)
    }
    onActivateRequested: root.controller.activateCursor()
    onCloseRequested: root.controller.ownerWidget.close()
    onTabRequested: function(direction) {
      root.controller.ownerWidget.switchPanel(direction)
    }

    Presentation.PanelHead {
      id: head
      x: gutter; width: parent.width - 2 * x
      panel: root.controller; icon: "grid_view"; title: "Workspaces"
      status: root.occupied + " in use · " + root.windows + (root.windows === 1 ? " window" : " windows")
      value: root.currentId ? String(root.numberFor(root.currentId)) : "—"
    }
    Rectangle {
      x: head.x; y: head.height + 8; width: head.width; height: 1
      color: root.controller.dividerColor
    }
    Text {
      visible: workspaceList.count === 0
      y: workspaceList.y; width: parent.width; height: 30
      text: "No workspaces"; color: root.controller.controlMutedHigh
      font.family: root.family; font.pixelSize: Commons.Style.font.body
      verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter
    }
    ListView {
      id: workspaceList
      y: head.height + 17; width: parent.width; height: Math.max(0, parent.height - y)
      model: root.rows
      clip: true; boundsBehavior: Flickable.StopAtBounds; spacing: 4
      currentIndex: root.controller.cursorIndex
      delegate: Rectangle {
        id: row
        required property var modelData
        required property int index
        readonly property bool hasCursor: root.controller.cursorIndex === index
        readonly property bool current: modelData.focused === true
        width: ListView.view.width
        height: 30
        radius: root.controller.controlRadius
        color: current ? root.controller.controlActiveFillColor
          : hasCursor ? root.controller.controlHoverFillColor : "transparent"
        border.width: current || hasCursor ? root.controller.controlBorderWidth : 0
        border.color: root.controller.controlAccent

        Rectangle {
          id: badge
          x: head.gutter; anchors.verticalCenter: parent.verticalCenter
          width: root.badgeWidth; height: 17; radius: Math.min(4, root.controller.controlRadius)
          color: root.controller.controlFillColor
          border.width: root.controller.controlBorderWidth
          border.color: row.current ? root.controller.controlAccent : root.controller.controlBorderColor
          Text {
            anchors.centerIn: parent
            text: root.numberFor(row.modelData.id)
            font.family: root.family; font.pixelSize: Commons.Style.font.caption
            color: row.current ? root.controller.controlAccent : root.controller.controlForeground
          }
        }
        Row {
          id: apps
          x: Math.max(head.gutter + head.textX + head.bearing, badge.x + badge.width + 5)
          anchors.verticalCenter: parent.verticalCenter; spacing: 4
          readonly property int capacity: Math.max(0, Math.floor((countLabel.x - x) / 20))
          Repeater {
            model: root.workspaceService?.windowClasses?.(row.modelData.id, apps.capacity) || []
            delegate: Item {
              id: app
              required property string modelData
              width: 16; height: 16
              Image {
                id: image
                anchors.fill: parent; fillMode: Image.PreserveAspectFit
                sourceSize: Qt.size(16, 16); source: root.iconFor(app.modelData)
              }
              Loader {
                anchors.fill: parent; active: image.status !== Image.Ready
                sourceComponent: Presentation.PanelGlyph {
                  text: "apps"; color: root.controller.controlMutedHigh
                }
              }
            }
          }
        }
        Presentation.PanelGlyph {
          id: countLabel
          anchors.right: parent.right; anchors.rightMargin: head.gutter
          height: parent.height; inkAlignment: Text.AlignRight
          text: row.modelData.windowCount + (row.modelData.windowCount === 1 ? " window" : " windows")
          color: root.controller.controlMutedHigh
          font.family: root.family; font.pixelSize: Commons.Style.font.caption
        }
        MouseArea {
          anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
          onPositionChanged: root.controller.cursorIndex = row.index
          onClicked: {
            root.controller.cursorIndex = row.index
            root.controller.activateCursor()
          }
        }
      }
    }
  }
}
