pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons as Commons
import qs.Ui as Ui
import "../hancore.shibumi.state/lib/presentation" as Presentation

ShibumiPanel {
  id: panel

  required property var ownerWidget
  required property var storage
  readonly property color unmountedAccent: ownerWidget
    && ownerWidget.stateService
    && typeof ownerWidget.stateService.paletteColor === "function"
    ? ownerWidget.stateService.paletteColor("color04") : panel.controlAccent
  readonly property int driveGroupSpacing: Commons.Style.space(6)
  property string activeView: "drives"
  property string detailSource: "root"
  readonly property var detailDrive: driveForSource(detailSource)
  readonly property var selectedDrive: driveForSource(ownerWidget.selectedSource)
  readonly property bool inDetails: activeView === "info"
  readonly property bool rootReady: !!storage?.available && storage.totalBytes > 0
    && Number.isFinite(storage.usedBytes) && Number.isFinite(storage.freeBytes)
  readonly property int driveCount: storage?.drives.length ?? 0
  readonly property string family: bar ? bar.fontFamily : Commons.Style.font.family

  owner: ownerWidget
  open: ownerWidget.opened
  focusTarget: keyCatcher
  contentWidth: fittedContentWidth(Commons.Style.space(390))
  contentHeight: fittedContentHeight(content.childrenRect.height)

  function capacity(bytes) {
    const value = Math.max(0, Number(bytes) || 0)
    if (value >= 1000000000000)
      return (value / 1000000000000).toFixed(value >= 10000000000000 ? 0 : 1)
        + " TB"
    if (value >= 1000000000)
      return (value / 1000000000).toFixed(value >= 100000000000 ? 0 : 1)
        + " GB"
    return (value / 1000000).toFixed(0) + " MB"
  }

  function dataSize(bytes) {
    const value = Math.max(0, Number(bytes) || 0)
    if (value >= 1099511627776)
      return (value / 1099511627776).toFixed(1) + " TiB"
    return (value / 1073741824).toFixed(1) + " GiB"
  }

  function usage(drive) {
    return drive ? drive.percent : rootReady ? storage.percent : -1
  }

  function usedSummary(drive) {
    if (usage(drive) < 0) return drive && !drive.mountedVolumes
      ? dataSize(drive.sizeBytes) + " · not mounted" : "—"
    const source = drive || storage
    const tib = source.totalBytes >= 1099511627776
    const unit = tib ? 1099511627776 : 1073741824
    const digits = tib || source.totalBytes < 10 * unit ? 1 : 0
    return (source.usedBytes / unit).toFixed(digits) + " of "
      + (source.totalBytes / unit).toFixed(digits) + (tib ? " TiB" : " GiB")
  }

  function driveName(drive) {
    return drive ? String(drive.model || drive.name) : "Root filesystem"
  }

  function driveIcon(driveType) {
    if (driveType === "usb") return ""
    if (driveType === "nvme") return "󰢮"
    if (driveType === "ssd") return "󰭳"
    return "󰋊"
  }

  function driveForSource(source) {
    const target = String(source || "")
    const rows = storage && Array.isArray(storage.drives)
      ? storage.drives : []
    for (let index = 0; index < rows.length; index++) {
      if (String(rows[index].path || "") === target) return rows[index]
    }
    return null
  }

  // Track the path, not an inventory index that can change on hotplug.
  property string cursorSource: ""
  readonly property var cursorDrive: driveForSource(cursorSource || ownerWidget.selectedSource)
  readonly property int cursorIndex: cursorDrive ? storage.drives.indexOf(cursorDrive) + 1 : 0

  function cursorRow() {
    return cursorIndex ? driveRows.itemAt(cursorIndex - 1) : rootRow
  }

  function revealCursor() {
    if (!open || inDetails || !cursorSource) return
    const row = cursorRow()
    if (!row) return
    const y = row.mapToItem(content, 0, 0).y
    viewport.contentY = Math.max(0, Math.min(y, Math.max(viewport.contentY, y + row.height - viewport.height)))
  }

  function moveCursor(dy) {
    if (!dy || inDetails) return
    const count = driveCount + 1
    const next = (cursorIndex + dy + count) % count
    cursorSource = next ? storage.drives[next - 1].path : "root"
    revealCursor()
  }

  onOpenChanged: cursorSource = ""
  onCursorIndexChanged: if (cursorSource) Qt.callLater(revealCursor)

  function showInfo(source) {
    detailSource = driveForSource(source) ? source : "root"
    activeView = "info"
  }

  onDetailDriveChanged: if (inDetails && detailSource !== "root" && !detailDrive) activeView = "drives"
  onInDetailsChanged: {
    viewport.contentY = 0
    if (!inDetails && cursorSource) Qt.callLater(revealCursor)
  }

  function detailRows() {
    const drive = detailDrive
    if (!drive) return [
      { label: "DEVICE", value: rootReady ? storage.rootDevice || "/" : "—" },
      { label: "TYPE", value: "ROOT FILESYSTEM" },
      { label: "MOUNT", value: "/" },
      { label: "CAPACITY", value: rootReady ? dataSize(storage.totalBytes) : "—" },
      { label: "USED", value: rootReady ? dataSize(storage.usedBytes) : "—" },
      { label: "FREE", value: rootReady ? dataSize(storage.freeBytes) : "—" },
      { label: "USAGE", value: rootReady ? storage.percent + "%" : "—" }
    ]
    return [
      { label: "DEVICE", value: String(drive.path || "—") },
      { label: "TYPE", value: String(drive.media || "—") },
      { label: "TRANSPORT", value: String(drive.transport || "—").toUpperCase() },
      { label: "CAPACITY", value: capacity(drive.sizeBytes) },
      { label: "FILESYSTEM", value: String(drive.fileSystems || "—") },
      { label: "MOUNT", value: String(drive.mountSummary || "—") },
      { label: "REMOVABLE", value: drive.removable ? "YES" : "NO" }
    ]
  }

  Ui.PanelKeyCatcher {
    Keys.forwardTo: [panel.activationFilter]
    id: keyCatcher
    anchors.fill: parent
    onCloseRequested: {
      if (panel.inDetails) panel.activeView = "drives"
      else panel.ownerWidget.close()
    }
    onMoveRequested: (dx, dy) => panel.moveCursor(dy)
    onActivateRequested: if (!panel.inDetails) panel.cursorRow()?.choose()
    onTextKey: text => {
      if (!panel.inDetails && text.toLowerCase() === "i") panel.showInfo(panel.cursorDrive?.path || "root")
    }
    onTabRequested: function(direction) {
      panel.ownerWidget.switchPanel(direction)
    }

    Flickable {
      id: viewport
      anchors.fill: parent
      contentWidth: width; contentHeight: content.implicitHeight
      clip: interactive; interactive: contentHeight > height
      boundsBehavior: Flickable.StopAtBounds

      Column {
        id: content
        width: viewport.width
        spacing: Commons.Style.space(10)

        Presentation.PanelHead {
          id: head
          panel: panel; iconFamily: panel.family
          x: panel.inDetails ? 0 : gutter
          width: parent.width - x
          icon: panel.driveIcon(panel.inDetails ? panel.detailDrive?.driveType : "root")
          title: panel.inDetails ? panel.driveName(panel.detailDrive) : "Storage"
          status: panel.inDetails ? panel.detailDrive?.path || (panel.rootReady ? panel.storage.rootDevice || "/" : "—")
            : panel.driveName(panel.selectedDrive) + " · " + panel.driveCount + (panel.driveCount === 1 ? " drive" : " drives")
          readonly property int percent: panel.usage(panel.selectedDrive)
          value: panel.inDetails ? "" : percent >= 0 ? percent + "%" : "—"
          Presentation.PanelAction {
            panel: panel; label: "Back"; visible: panel.inDetails
            onClicked: panel.activeView = "drives"
          }
        }
        Rectangle { width: parent.width; height: 1; color: panel.controlBorderColor }

        Column {
          visible: !panel.inDetails
          width: parent.width; height: visible ? implicitHeight : 0
          spacing: panel.driveGroupSpacing
          DriveRow { id: rootRow; drive: null }
          Text {
            width: parent.width; visible: text !== ""
            text: panel.storage?.inventoryLoading ? "Scanning drives …"
              : panel.driveCount ? "" : panel.storage?.inventoryError
                || (panel.storage?.inventoryAvailable ? "No physical drives found" : "")
            textFormat: Text.PlainText; wrapMode: Text.Wrap
            color: panel.storage?.inventoryError ? panel.bar.urgent : panel.controlMutedHigh
            font.family: panel.family; font.pixelSize: Commons.Style.font.body
          }
          Repeater {
            id: driveRows
            model: panel.driveCount
            delegate: DriveRow {
              required property int index
              drive: panel.storage?.drives[index] ?? null
            }
          }
        }

        Column {
          id: infoView
          visible: panel.inDetails
          width: parent.width; height: visible ? implicitHeight : 0
          spacing: Commons.Style.space(8)
          Repeater {
            model: panel.inDetails ? panel.detailRows() : []
            delegate: DetailRow {
              required property var modelData
              label: modelData.label; value: modelData.value
            }
          }
          DetailRow {
            visible: (panel.detailDrive?.volumes.length ?? 0) > 0
            label: "VOLUMES"; value: visible ? String(panel.detailDrive.volumes.length) : ""
          }
          Repeater {
            model: panel.inDetails ? panel.detailDrive?.volumes || [] : []
            delegate: Column {
              required property var modelData
              width: infoView.width
              DetailRow {
                label: String(parent.modelData.path || "")
                value: panel.capacity(parent.modelData.sizeBytes)
                volume: true
              }
              Text {
                width: parent.width; height: Commons.Style.space(14)
                text: String(parent.modelData.fileSystem || "No filesystem")
                  + " · " + (parent.modelData.mounted ? String(parent.modelData.mountPoint || "Mounted") : "Not mounted")
                textFormat: Text.PlainText; color: panel.controlMutedHigh; elide: Text.ElideMiddle
                font.family: panel.family; font.pixelSize: Commons.Style.font.caption
              }
            }
          }
        }
      }
    }
  }

  component DriveRow: Rectangle {
    id: row
    required property var drive
    readonly property string source: drive ? drive.path : "root"
    readonly property int percent: panel.usage(drive)
    readonly property bool selected: panel.ownerWidget.selectedSource === source && percent >= 0
    readonly property bool hovered: drivePointer.containsMouse
    readonly property bool current: !!panel.cursorSource && source === (panel.cursorDrive?.path || "root")
    readonly property bool mounted: drive?.mountedVolumes !== 0
    width: parent.width; implicitHeight: Commons.Style.space(mounted ? 56 : 43)
    radius: panel.controlRadius
    color: selected ? panel.controlActiveFillColor
      : hovered ? panel.controlHoverFillColor : panel.controlFillColor
    border.width: panel.controlBorderWidth
    border.color: selected || activeFocus ? panel.controlAccent
      : current ? panel.controlForeground
      : hovered ? panel.controlHoverBorderColor : panel.controlBorderColor
    Behavior on color { ColorAnimation { duration: 120 } }
    activeFocusOnTab: percent >= 0
    Accessible.role: Accessible.Button
    Accessible.name: "Show " + panel.driveName(drive) + " in the storage bar"
    Accessible.onPressAction: choose()
    function choose() {
      if (percent < 0) return
      if (panel.cursorSource) panel.cursorSource = source
      panel.ownerWidget.setStorageSource(source)
    }
    Keys.onReturnPressed: choose()
    Keys.onEnterPressed: choose()
    Keys.onSpacePressed: choose()

    MouseArea {
      id: drivePointer
      anchors.fill: parent
      enabled: row.percent >= 0
      hoverEnabled: true
      cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
      onClicked: row.choose()
    }
    Item {
      x: head.gutter; y: Commons.Style.space(6)
      width: parent.width - 2 * x; height: Commons.Style.space(31)
      Presentation.PanelGlyph {
        width: head.slot; height: parent.height
        text: panel.driveIcon(row.drive?.driveType); color: panel.controlAccent
        font.family: panel.family; font.pixelSize: Commons.Style.font.iconLarge
      }
      Column {
        x: head.textX; width: metric.x - x - head.gutter
        Text {
          width: parent.width; height: Commons.Style.space(17)
          text: panel.driveName(row.drive); textFormat: Text.PlainText
          leftPadding: head.bearing
          verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight
          color: row.drive?.mountedVolumes === 0 ? panel.unmountedAccent : panel.controlForeground
          font.family: panel.family; font.pixelSize: Commons.Style.font.body
        }
        Text {
          width: parent.width; height: Commons.Style.space(14)
          leftPadding: head.bearing
          text: panel.usedSummary(row.drive) + (row.selected ? " · IN BAR" : "")
          verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight
          color: panel.controlMutedHigh
          font.family: panel.family; font.pixelSize: Commons.Style.font.caption
        }
      }
      Presentation.PanelGlyph {
        id: metric
        anchors.right: info.left; anchors.rightMargin: head.gutter
        height: parent.height; inkAlignment: Text.AlignRight
        text: row.percent >= 0 ? row.percent + "%" : "—"
        color: panel.controlForeground; font.family: panel.family
      }
      InfoAction {
        id: info
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        onClicked: panel.showInfo(row.source)
      }
    }
    Rectangle {
      visible: row.mounted
      x: head.gutter; width: parent.width - 2 * x
      anchors.bottom: parent.bottom; anchors.bottomMargin: Commons.Style.space(7)
      height: Commons.Style.space(5); radius: height / 2
      color: panel.controlBorderColor
      Rectangle {
        width: parent.width * Math.max(0, row.percent) / 100
        height: parent.height; radius: parent.radius; color: panel.controlAccent
      }
    }
  }

  component InfoAction: Ui.CursorSurface {
    id: infoAction
    signal clicked()

    z: 3
    implicitWidth: Commons.Style.space(28)
    implicitHeight: Commons.Style.space(28)
    activeFocusOnTab: true
    radius: panel.controlRadius
    foreground: panel.bar.foreground
    accent: panel.controlAccent
    Accessible.role: Accessible.Button
    Accessible.name: "LSBLK INFO"
    Accessible.onPressAction: clicked()

    Rectangle {
      anchors.fill: parent
      radius: infoAction.radius
      color: infoPointer.containsMouse || infoAction.activeFocus
        ? panel.controlHoverFillColor : "transparent"
      border.width: infoAction.activeFocus ? panel.controlBorderWidth : 0
      border.color: panel.controlAccent

      Behavior on color { ColorAnimation { duration: 120 } }
    }

    Rectangle {
      id: infoRing
      anchors.centerIn: parent
      width: 18
      height: 18
      radius: 9
      color: "transparent"
      border.width: 1
      border.color: panel.controlAccent
      antialiasing: true

      Rectangle {
        id: infoDot
        anchors.horizontalCenter: parent.horizontalCenter
        y: 4
        width: 2
        height: 2
        radius: 1
        color: panel.controlAccent
        antialiasing: true
      }

      Rectangle {
        id: infoStem
        anchors.horizontalCenter: parent.horizontalCenter
        y: 7
        width: 2
        height: 6
        radius: 1
        color: panel.controlAccent
        antialiasing: true
      }
    }

    MouseArea {
      id: infoPointer
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onContainsMouseChanged: infoAction.hasCursor = containsMouse
      onClicked: infoAction.clicked()
    }

    Keys.onReturnPressed: infoAction.clicked()
    Keys.onEnterPressed: infoAction.clicked()
    Keys.onSpacePressed: infoAction.clicked()

  }

  component DetailRow: Item {
    id: detailRow
    required property string label
    required property string value
    property bool volume: false
    width: parent.width; implicitHeight: Commons.Style.space(volume ? 17 : 21)
    Text {
      anchors.verticalCenter: parent.verticalCenter
      width: parent.width * (detailRow.volume ? 0.66 : 0.34)
      text: detailRow.label; textFormat: Text.PlainText; elide: Text.ElideMiddle
      color: detailRow.volume ? panel.controlForeground : panel.controlMutedHigh
      font.family: panel.family; font.pixelSize: Commons.Style.font.caption
      font.weight: Font.Medium; font.letterSpacing: 0.4
    }
    Presentation.PanelGlyph {
      anchors.right: parent.right; height: parent.height
      width: parent.width * (detailRow.volume ? 0.34 : 0.66)
      text: detailRow.value; textFormat: Text.PlainText
      color: panel.bar.foreground; inkAlignment: truncated ? 0 : Text.AlignRight
      elide: Text.ElideMiddle
      font.family: panel.family; font.pixelSize: Commons.Style.font.body
    }
  }
}
