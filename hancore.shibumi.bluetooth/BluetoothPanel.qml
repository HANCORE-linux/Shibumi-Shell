pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons as Commons
import qs.Ui as Ui
import "../hancore.shibumi.state/lib/presentation" as Presentation

ShibumiPanel {
  id: panel

  required property var ownerWidget
  required property var bluetoothService
  property int selectedIndex: 0
  property bool cursorActive: false
  property bool actionFocused: false
  property string selectedAddress: ""

  readonly property var rows: {
    const result = []
    const append = function(section, values) {
      const list = Array.isArray(values) ? values : []
      for (let i = 0; i < list.length; i++)
        if (list[i]) result.push({ section: section, device: list[i] })
    }
    append("connected", bluetoothService.connectedDevices)
    append("paired", bluetoothService.knownDevices)
    if (bluetoothService.discovering)
      append("available", bluetoothService.discoveredDevices)
    return result
  }

  owner: ownerWidget
  open: ownerWidget.opened && bluetoothService && bluetoothService.ready
  focusTarget: keyCatcher
  contentWidth: fittedContentWidth(Commons.Style.space(380))
  contentHeight: fittedContentHeight(contentColumn.implicitHeight,
    Commons.Style.space(620))

  function sectionLabel(section) {
    if (section === "connected") return "CONNECTED"
    if (section === "paired") return "PAIRED"
    return "AVAILABLE"
  }

  function sectionStarts(index) {
    const current = rowAt(index)
    if (!current) return false
    const previous = rowAt(index - 1)
    return !previous || previous.section !== current.section
  }

  function rowAt(index) {
    return index >= 0 && index < rows.length ? rows[index] : null
  }

  function deviceAddress(device) {
    return device ? String(device.address || "") : ""
  }

  function canForget(row) {
    return row && (row.section === "connected" || row.section === "paired")
  }

  function primaryAction(row) {
    if (!row || !row.device) return false
    const result = row.device.connected
      ? bluetoothService.disconnectDevice(row.device)
      : bluetoothService.connectDevice(row.device)
    return result && result.ok === true
  }

  function forget(row) {
    if (!canForget(row)) return false
    const result = bluetoothService.forgetDevice(row.device)
    return result && result.ok === true
  }

  function batteryStatusText(device) {
    if (!device || !device.batteryAvailable) return ""
    const icon = String(device.icon || "").toLowerCase()
    // BlueZ may expose coarse or stale phone charge without provenance, and
    // Quickshell does not expose Battery1.Source or an update timestamp.
    if (icon === "phone" || icon === "smartphone") return ""
    const battery = Number(device.battery)
    if (!Number.isFinite(battery) || battery < 0 || battery > 1) return ""
    return Math.round(battery * 100) + "%"
  }

  function statusText(row) {
    if (!row || !row.device) return ""
    void(bluetoothService.pendingActions)
    const device = row.device
    const pending = bluetoothService.pendingAction(deviceAddress(device))
    if (pending === "forgetting") return "Forgetting..."
    if (pending === "disconnecting" || Number(device.state) === 2)
      return "Disconnecting..."
    if (pending === "connecting" || Number(device.state) === 3
        || device.pairing === true) return "Connecting..."
    if (device.connected) {
      const batteryText = batteryStatusText(device)
      if (batteryText !== "") return "Connected · " + batteryText
      return "Connected"
    }
    return row.section === "paired" ? "Paired" : "Available"
  }

  function resetCursor() {
    selectedIndex = 0
    selectedAddress = rows.length > 0 ? deviceAddress(rows[0].device) : ""
    cursorActive = false
    actionFocused = false
  }

  function moveCursor(delta) {
    if (rows.length === 0) return
    selectedIndex = Math.max(0, Math.min(rows.length - 1, selectedIndex + delta))
    selectedAddress = deviceAddress(rows[selectedIndex].device)
    actionFocused = false
    ensureVisibleForIndex(selectedIndex)
  }

  function moveCursorHorizontal(delta) {
    const row = rowAt(selectedIndex)
    if (!canForget(row)) return
    actionFocused = delta > 0
  }

  function activateCursor() {
    const row = rowAt(selectedIndex)
    if (!row) return
    if (actionFocused) forget(row)
    else primaryAction(row)
  }

  function reselectAddress() {
    if (rows.length === 0) {
      selectedIndex = 0
      selectedAddress = ""
      actionFocused = false
      return
    }
    for (let i = 0; i < rows.length; i++) {
      if (deviceAddress(rows[i].device) === selectedAddress) {
        selectedIndex = i
        if (!canForget(rows[i])) actionFocused = false
        return
      }
    }
    selectedIndex = Math.max(0, Math.min(rows.length - 1, selectedIndex))
    selectedAddress = deviceAddress(rows[selectedIndex].device)
    actionFocused = false
  }

  function ensureVisibleForIndex(index) {
    if (!deviceRepeater || index < 0 || index >= deviceRepeater.count) return
    const item = deviceRepeater.itemAt(index)
    if (!item || !deviceFlick) return
    const point = item.mapToItem(deviceFlick.contentItem, 0, 0)
    const top = point.y
    const bottom = top + item.height
    if (top < deviceFlick.contentY)
      deviceFlick.contentY = Math.max(0, top - Commons.Style.space(4))
    else if (bottom > deviceFlick.contentY + deviceFlick.height)
      deviceFlick.contentY = Math.max(0,
        bottom - deviceFlick.height + Commons.Style.space(4))
  }

  function heroStatus() {
    if (!bluetoothService.adapterAvailable) return "NO ADAPTER"
    if (!bluetoothService.radioEnabled) return "TURNED OFF"
    if (bluetoothService.discovering) return "SCANNING FOR DEVICES"
    if (bluetoothService.connectedCount > 0)
      return bluetoothService.connectedCount + " CONNECTED"
    return "READY"
  }

  onOpenChanged: if (open) resetCursor()
  onRowsChanged: reselectAddress()

  Ui.PanelKeyCatcher {
    id: keyCatcher
    anchors.fill: parent
    onCloseRequested: panel.ownerWidget.close()
    onTabRequested: function(direction) { panel.ownerWidget.switchPanel(direction) }
    onMoveRequested: function(dx, dy) {
      if (!panel.cursorActive) {
        panel.cursorActive = true
        return
      }
      if (dy !== 0) panel.moveCursor(dy)
      else if (dx !== 0) panel.moveCursorHorizontal(dx)
    }
    Keys.forwardTo: [panel.activationFilter]
    onActivateRequested: if (panel.cursorActive) panel.activateCursor()
    onDeleteRequested: if (panel.cursorActive)
      panel.forget(panel.rowAt(panel.selectedIndex))

    Column {
      id: contentColumn
      width: parent.width
      spacing: Commons.Style.space(10)

      Presentation.PanelHead {
        id: head
        panel: panel
        title: "Bluetooth"
        status: panel.heroStatus()
        icon: !panel.bluetoothService.radioEnabled ? "\uE1A9"
          : panel.bluetoothService.connectedCount > 0 ? "\uE1A8" : "\uE1A7"

        Presentation.PanelAction {
          panel: panel
          icon: panel.bluetoothService.discovering ? "sync" : "refresh"
          label: "Scan for devices"
          enabled: panel.bluetoothService.adapterAvailable && panel.bluetoothService.adapterEnabled
          onClicked: panel.bluetoothService.restartDiscovery()
        }
        Presentation.PanelSwitch {
          id: heroPowerToggle
          panel: panel
          anchors.verticalCenter: parent.verticalCenter
          enabled: panel.bluetoothService.adapterAvailable
          checked: enabled && panel.bluetoothService.radioEnabled
          label: checked ? "Turn Bluetooth off" : "Turn Bluetooth on"
          onToggled: panel.bluetoothService.toggleBluetooth()

          Presentation.ShibumiPanelToolTip {
            panel: panel
            visible: heroPowerToggle.containsMouse && heroPowerToggle.enabled
            text: heroPowerToggle.label
          }
        }
      }

      Ui.PanelSeparator { width: parent.width }

      Text {
        width: parent.width
        visible: !panel.bluetoothService.radioEnabled
        text: panel.bluetoothService.adapterAvailable ? "Bluetooth is off" : "No Bluetooth adapter"
        color: panel.bar ? Qt.rgba(panel.bar.foreground.r,
          panel.bar.foreground.g, panel.bar.foreground.b, 0.48)
          : Commons.Color.foreground
        font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
        font.pixelSize: Commons.Style.font.body
        horizontalAlignment: Text.AlignHCenter
        renderType: Text.NativeRendering
      }

      Flickable {
        id: deviceFlick
        x: -head.gutter
        width: parent.width + 2 * head.gutter
        height: panel.bluetoothService.radioEnabled
          ? Math.min(deviceColumn.implicitHeight, Commons.Style.space(400)) : 0
        visible: panel.bluetoothService.radioEnabled
        contentWidth: width
        contentHeight: deviceColumn.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height

        Column {
          id: deviceColumn
          width: deviceFlick.width
          spacing: Commons.Style.space(6)

          Repeater {
            id: deviceRepeater
            model: panel.rows

            DeviceEntry {
              required property var modelData
              required property int index
              width: deviceColumn.width
              entry: modelData
              rowIndex: index
              sectionStart: panel.sectionStarts(index)
            }
          }

          Text {
            width: parent.width
            visible: panel.rows.length === 0
            text: panel.bluetoothService.discovering
              ? "Scanning for devices..." : "No Bluetooth devices found"
            color: panel.bar ? Qt.rgba(panel.bar.foreground.r,
              panel.bar.foreground.g, panel.bar.foreground.b, 0.48)
              : Commons.Color.foreground
            font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
            font.pixelSize: Commons.Style.font.body
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            renderType: Text.NativeRendering
          }
        }
      }

    }
  }

  component SectionLabel: Text {
    color: panel.bar ? Qt.rgba(panel.bar.foreground.r,
      panel.bar.foreground.g, panel.bar.foreground.b, 0.58)
      : Commons.Color.foreground
    font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
    font.pixelSize: Commons.Style.font.caption
    font.letterSpacing: 1.2
    font.weight: Font.Medium
    renderType: Text.NativeRendering
  }

  component DeviceEntry: Column {
    id: entryItem
    required property var entry
    required property int rowIndex
    required property bool sectionStart
    readonly property var device: entry ? entry.device : null
    readonly property bool connected: device && device.connected === true
    readonly property bool forgettable: panel.canForget(entry)
    readonly property bool selected: panel.cursorActive
      && panel.selectedIndex === rowIndex
    spacing: Commons.Style.space(4)

    SectionLabel {
      visible: entryItem.sectionStart
      x: head.gutter - head.bearing
      width: parent.width - 2 * x
      text: panel.sectionLabel(entryItem.entry.section)
    }

    Ui.CursorSurface {
      id: deviceSurface
      width: parent.width
      implicitHeight: Commons.Style.space(42)
      radius: panel.controlRadius
      bordered: true
      current: entryItem.connected
      hasCursor: entryItem.selected && !panel.actionFocused
      foreground: panel.bar ? panel.bar.foreground : Commons.Color.foreground
      accent: panel.bar ? panel.bar.urgent : Commons.Color.accent

      Presentation.PanelGlyph {
        x: head.gutter
        width: head.slot; height: parent.height
        text: entryItem.connected ? "\uE1A8" : "\uE1A7"
        color: entryItem.connected ? panel.controlAccent : deviceSurface.foreground
        font.pixelSize: Commons.Style.font.heading
      }

      Column {
        x: head.gutter + head.textX
        width: parent.width - x - forgetAction.width - head.gutter
        anchors.verticalCenter: parent.verticalCenter

        Text {
          width: parent.width; height: Commons.Style.space(18)
          text: panel.bluetoothService.deviceLabel(entryItem.device) || "Device"
          textFormat: Text.PlainText
          color: deviceSurface.foreground
          font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
          font.pixelSize: Commons.Style.font.body
          font.weight: entryItem.connected ? Font.DemiBold : Font.Normal
          verticalAlignment: Text.AlignVCenter
          elide: Text.ElideRight
          renderType: Text.NativeRendering
        }
        Text {
          width: parent.width; height: Commons.Style.space(14)
          leftPadding: head.bearing
          text: panel.statusText(entryItem.entry)
          color: panel.controlMutedHigh
          font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
          font.pixelSize: Commons.Style.font.caption
          verticalAlignment: Text.AlignVCenter
          elide: Text.ElideRight
          renderType: Text.NativeRendering
        }
      }

      MouseArea {
        id: deviceMouse
        anchors.fill: parent
        anchors.rightMargin: forgetAction.visible ? forgetAction.width : 0
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onContainsMouseChanged: if (containsMouse) {
          panel.cursorActive = true
          panel.selectedIndex = entryItem.rowIndex
          panel.selectedAddress = panel.deviceAddress(entryItem.device)
          panel.actionFocused = false
        }
        onClicked: panel.primaryAction(entryItem.entry)
      }
      MouseArea {
        id: forgetAction
        visible: entryItem.forgettable && (entryItem.selected || deviceMouse.containsMouse)
        width: Commons.Style.space(28); height: width
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: panel.forget(entryItem.entry)

        Rectangle {
          anchors.fill: parent
          visible: forgetAction.containsMouse || (entryItem.selected && panel.actionFocused)
          color: panel.controlHoverFillColor
          border.width: panel.controlBorderWidth
          border.color: panel.controlBorderColor
          radius: panel.controlRadius
        }
        Presentation.PanelGlyph {
          anchors.fill: parent
          inkAlignment: Text.AlignHCenter
          text: "delete"
          color: forgetAction.containsMouse || (entryItem.selected && panel.actionFocused)
            ? panel.controlAccent : panel.controlForeground
        }
        Presentation.ShibumiPanelToolTip {
          panel: panel
          visible: forgetAction.containsMouse
          text: "Forget device"
        }
      }
    }
  }
}
