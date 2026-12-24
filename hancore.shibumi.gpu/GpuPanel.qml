pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons as Commons
import qs.Ui as Ui
import "../hancore.shibumi.state/lib/presentation" as Presentation

ShibumiPanel {
  id: panel

  required property var ownerWidget
  required property var gpuTelemetry
  readonly property var selectedGpu: ownerWidget
    ? ownerWidget.selectedGpu : null
  readonly property var devices: {
    const cards = gpuTelemetry?.devices || []
    const first = gpuTelemetry?.defaultDevice
    return first ? [first].concat(cards.filter(card => card.id !== first.id)) : cards
  }
  readonly property bool loadKnown: selectedGpu?.utilization >= 0
  readonly property bool intel: selectedGpu?.driverName === "xe" || selectedGpu?.driverName === "i915"
  readonly property bool selectorVisible: devices.length > 1 || (!!ownerWidget
    && ownerWidget.configuredDeviceId !== "auto" && ownerWidget.configuredDeviceId !== gpuTelemetry?.defaultDevice?.id)
  readonly property int sourceChoiceCount: devices.length + 1
  readonly property string deviceSignature: devices.map(function(device) {
    return String(device.id || "")
  }).join("|")
  property int sourceCursor: 0

  owner: ownerWidget
  open: ownerWidget.opened
  focusTarget: keyCatcher
  contentWidth: fittedContentWidth(Commons.Style.space(360))
  contentHeight: fittedContentHeight(content.implicitHeight)

  function makerLabel(device) {
    if (!device) return "--"
    return [device.maker, device.chipMaker, device.driverName === "nouveau" ? "nouveau" : ""]
      .filter(Boolean).join(" · ") || "--"
  }

  function fanLabel(device) {
    if (!device) return ""
    return [device.fanRpm >= 0 ? device.fanRpm + " RPM" : "",
      device.fanPercent >= 0 ? device.fanPercent + "%" : ""].filter(Boolean).join(" · ")
  }

  function slotLabel(device) {
    if (!device) return ""
    const id = String(device.id || "")
    return id.indexOf("pci:") === 0 ? id.substring(4) : id
  }

  function selectDevice(deviceId) {
    return ownerWidget && typeof ownerWidget.setGpuDevice === "function"
      ? ownerWidget.setGpuDevice(deviceId) : false
  }

  function syncSourceCursor() {
    const configured = ownerWidget
      ? String(ownerWidget.configuredDeviceId || "auto") : "auto"
    sourceCursor = 0
    if (configured === "auto") return
    for (let index = 0; index < devices.length; index++) {
      if (String(devices[index].id || "") === configured) {
        sourceCursor = index + 1
        return
      }
    }
  }

  function ensureSourceCursorVisible() {
    if (!selectorVisible || !sourceViewport) return
    const target = sourceCursor === 0 ? automaticChoice
      : deviceRepeater.itemAt(sourceCursor - 1)
    if (!target) return
    const mapped = target.mapToItem(content, 0, 0)
    const top = mapped.y
    const bottom = top + target.height
    if (top < sourceViewport.contentY)
      sourceViewport.contentY = Math.max(0, top)
    else if (bottom > sourceViewport.contentY + sourceViewport.height)
      sourceViewport.contentY = Math.min(
        Math.max(0, sourceViewport.contentHeight - sourceViewport.height),
        bottom - sourceViewport.height)
  }

  function moveSourceCursor(dx, dy) {
    if (!selectorVisible || sourceChoiceCount <= 0) return false
    const delta = dy !== 0 ? dy : dx
    if (delta === 0) return false
    sourceCursor = (sourceCursor + (delta > 0 ? 1 : -1)
      + sourceChoiceCount) % sourceChoiceCount
    Qt.callLater(ensureSourceCursorVisible)
    return true
  }

  function activateSourceCursor() {
    if (!selectorVisible || sourceCursor < 0
        || sourceCursor >= sourceChoiceCount) return false
    const deviceId = sourceCursor === 0 ? "auto"
      : String(devices[sourceCursor - 1].id || "")
    return selectDevice(deviceId)
  }

  onDeviceSignatureChanged: {
    if (sourceCursor >= sourceChoiceCount) sourceCursor = 0
    syncSourceCursor()
  }
  onOpenChanged: if (open) {
    syncSourceCursor()
    Qt.callLater(ensureSourceCursorVisible)
  }

  property Connections ownerConnections: Connections {
    target: panel.ownerWidget
    function onConfiguredDeviceIdChanged() { panel.syncSourceCursor() }
  }

  component ClockRow: Item {
    required property string label
    required property string value
    visible: value !== ""
    width: parent.width; height: Commons.Style.space(18)
    Presentation.PanelGlyph {
      height: parent.height; text: parent.label.toUpperCase(); color: panel.controlMutedHigh
      font.family: panel.bar.fontFamily; font.pixelSize: Commons.Style.font.caption
    }
    Presentation.PanelGlyph {
      anchors.right: parent.right; height: parent.height; inkAlignment: Text.AlignRight
      text: parent.value; color: panel.controlForeground; font.family: panel.bar.fontFamily
    }
  }

  component DeviceChoice: Rectangle {
    id: choice

    required property string sourceId
    required property string label
    required property string detail
    required property string metric
    required property int cursorIndex
    property bool selected: false
    readonly property bool cursorSelected: panel.sourceCursor === cursorIndex
    readonly property bool hovered: pointer.containsMouse
    signal triggered()

    width: parent ? parent.width : 0
    implicitHeight: Commons.Style.space(42)
    radius: panel.controlRadius
    color: selected ? panel.controlActiveFillColor
      : hovered ? panel.controlHoverFillColor : panel.controlFillColor
    border.width: cursorSelected
      ? Math.max(1, panel.controlBorderWidth) : panel.controlBorderWidth
    border.color: activeFocus || (cursorSelected && !selected) ? panel.bar.foreground
      : selected ? panel.controlAccent
      : hovered ? panel.controlHoverBorderColor : panel.controlBorderColor
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: label + (detail !== "" ? " " + detail : "")
    Accessible.checked: selected
    Accessible.onPressAction: choice.triggered()

    Behavior on color { ColorAnimation { duration: 120 } }

    MouseArea {
      id: pointer
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: choice.triggered()
    }

    Row {
      anchors.fill: parent
      anchors.leftMargin: Commons.Style.space(9)
      anchors.rightMargin: Commons.Style.space(9)
      spacing: Commons.Style.space(8)

      Column {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - metricText.width - parent.spacing
        Text {
          width: parent.width; height: Commons.Style.space(17)
          verticalAlignment: Text.AlignVCenter; textFormat: Text.PlainText
          text: choice.label
          color: choice.selected ? panel.controlAccent : panel.bar.foreground
          font.family: panel.bar.fontFamily
          font.pixelSize: Commons.Style.font.body
          font.weight: choice.selected ? Font.DemiBold : Font.Normal
          elide: Text.ElideRight
        }

        Text {
          width: parent.width; height: Commons.Style.space(14)
          verticalAlignment: Text.AlignVCenter; textFormat: Text.PlainText
          text: choice.detail
          color: panel.bar.foreground
          opacity: 0.56
          font.family: panel.bar.fontFamily
          font.pixelSize: Commons.Style.font.caption
          elide: Text.ElideRight
        }
      }

      Presentation.PanelGlyph {
        id: metricText
        inkAlignment: Text.AlignRight
        anchors.verticalCenter: parent.verticalCenter
        text: choice.metric
        color: choice.selected ? panel.controlAccent : panel.controlMutedHigh
        font.family: panel.bar.fontFamily
        font.pixelSize: Commons.Style.font.body
        font.weight: Font.Medium
      }
    }

    Keys.onReturnPressed: triggered()
    Keys.onEnterPressed: triggered()
    Keys.onSpacePressed: triggered()
  }

  Ui.PanelKeyCatcher {
    Keys.forwardTo: [panel.activationFilter]
    id: keyCatcher
    anchors.fill: parent
    onCloseRequested: panel.ownerWidget.close()
    onTabRequested: function(direction) {
      panel.ownerWidget.switchPanel(direction)
    }
    onMoveRequested: function(dx, dy) { panel.moveSourceCursor(dx, dy) }
    onActivateRequested: panel.activateSourceCursor()

    Flickable {
      id: sourceViewport
      anchors.fill: parent
      contentWidth: width
      contentHeight: content.implicitHeight
      clip: contentHeight > height
      interactive: contentHeight > height
      boundsBehavior: Flickable.StopAtBounds

      Column {
        id: content
        width: sourceViewport.width
        spacing: Commons.Style.space(10)

      Presentation.PanelHead {
        panel: panel; iconFamily: panel.bar.fontFamily; icon: "󰢮"
        title: panel.selectedGpu?.name || "GPU"
        status: panel.selectedGpu ? panel.makerLabel(panel.selectedGpu) : "Unavailable"
        value: panel.loadKnown ? panel.selectedGpu.utilization + "%" : "--"
      }

      Rectangle {
        width: parent.width
        height: 1
        color: panel.controlBorderColor
      }

      Text {
        visible: panel.gpuTelemetry && panel.gpuTelemetry.probeFailed
        width: parent.width
        text: panel.selectedGpu ? "Last GPU refresh failed · showing previous sample"
          : "Last GPU refresh failed"
        color: panel.bar.foreground
        opacity: 0.58
        font.family: panel.bar.fontFamily
        font.pixelSize: Commons.Style.font.caption
        elide: Text.ElideRight
      }

      Text {
        visible: panel.ownerWidget
          && panel.ownerWidget.configuredDeviceMissing
        width: parent.width
        text: "Configured GPU is unavailable · using automatic fallback"
        color: panel.bar.foreground
        opacity: 0.58
        font.family: panel.bar.fontFamily
        font.pixelSize: Commons.Style.font.caption
        elide: Text.ElideRight
      }

      Row {
        width: parent.width; spacing: Commons.Style.space(panel.intel ? 18 : 16)
        WaterRing {
          id: loadRing
          anchors.verticalCenter: parent.verticalCenter
          percent: panel.loadKnown ? panel.selectedGpu.utilization : 0
          panelOpen: panel.open; waves: panel.loadKnown
          foreground: panel.controlForeground; accent: panel.controlAccent
          onWavesChanged: if (!waves) { displayedPercent = 0; repaint() }
        }
        Grid {
          readonly property var card: panel.selectedGpu
          anchors.verticalCenter: parent.verticalCenter
          width: parent.width - loadRing.width - parent.spacing
          columns: panel.intel ? 1 : 2
          columnSpacing: Commons.Style.space(8); rowSpacing: panel.intel ? 0 : Commons.Style.space(8)
          ClockRow {
            label: "Clock"
            value: panel.intel && (parent.card?.suspended || parent.card?.utilization === 0) ? "idle"
              : parent.card?.clockMHz > 0 ? parent.card.clockMHz + " MHz" : ""
          }
          ClockRow { label: "Max clock"; value: parent.card?.maxClockMHz > 0 ? parent.card.maxClockMHz + " MHz" : "" }
          ClockRow { label: "Memory"; value: parent.card?.sharedMemory ? "shared" : "" }
          Presentation.PanelStat {
            panel: panel; label: "Temperature"; visible: value !== ""
            value: parent.card?.temperatureC > 0 ? parent.card.temperatureC + "°C" : ""
          }
          Presentation.PanelStat {
            panel: panel; label: "Hotspot"; visible: value !== ""
            value: parent.card?.hotspotC >= 0 ? parent.card.hotspotC + "°C" : ""
          }
          Presentation.PanelStat {
            panel: panel; label: "VRAM"; visible: value !== ""
            value: parent.card?.memoryTotalMiB > 0 && parent.card.memoryUsedMiB >= 0
              ? (parent.card.memoryUsedMiB / 1024).toFixed(1) + " / "
                + (parent.card.memoryTotalMiB / 1024).toFixed(1) + " GiB" : ""
          }
          Presentation.PanelStat {
            panel: panel; label: "Power"; visible: value !== ""
            value: parent.card?.powerW >= 0 ? parent.card.powerW + " W" : ""
          }
          Presentation.PanelStat {
            panel: panel; label: "Fan"; visible: value !== ""
            value: panel.fanLabel(parent.card)
          }
          Presentation.PanelStat {
            panel: panel; label: "Driver"; visible: value !== ""
            value: parent.card?.driverVersion || ""
          }
        }
      }

      Rectangle {
        visible: panel.selectorVisible
        width: parent.width; height: 1
        color: panel.controlBorderColor
      }

      Column {
        id: sourceSelector
        visible: panel.selectorVisible
        width: parent.width
        height: visible ? implicitHeight : 0
        spacing: Commons.Style.space(6)

        Presentation.PanelGlyph {
          width: parent.width
          text: "BAR SOURCE"
          color: panel.bar.foreground
          opacity: 0.62
          font.family: panel.bar.fontFamily
          font.pixelSize: Commons.Style.font.caption
          font.weight: Font.Medium
        }

        DeviceChoice {
          id: automaticChoice
          sourceId: "auto"
          label: "Automatic"
          detail: panel.gpuTelemetry && panel.gpuTelemetry.defaultDevice
            ? panel.gpuTelemetry.defaultDevice.name.toUpperCase() : "First available GPU"
          metric: "AUTO"
          cursorIndex: 0
          selected: panel.ownerWidget
            && panel.ownerWidget.configuredDeviceId === "auto"
          onTriggered: {
            panel.sourceCursor = cursorIndex
            panel.selectDevice(sourceId)
          }
        }

        Repeater {
          id: deviceRepeater
          model: panel.devices.length

          delegate: DeviceChoice {
            required property int index
            readonly property var device: index >= 0
              && index < panel.devices.length ? panel.devices[index] : null
            sourceId: device ? String(device.id || "") : ""
            label: device
              ? String(device.name || device.driverName || "GPU") : "GPU"
            detail: device
              ? String(device.maker || device.chipMaker || "GPU").toUpperCase()
                + (panel.slotLabel(device) !== ""
                  ? " · " + panel.slotLabel(device) : "") : ""
            metric: device && device.utilization >= 0 ? device.utilization + "%" : "--"
            cursorIndex: index + 1
            selected: device && panel.ownerWidget
              && panel.ownerWidget.configuredDeviceId === sourceId
            onTriggered: {
              panel.sourceCursor = cursorIndex
              panel.selectDevice(sourceId)
            }
          }
        }
      }
      }
    }
  }
}
