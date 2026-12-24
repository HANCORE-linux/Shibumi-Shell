pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons as Commons
import qs.Ui as Ui
import "../hancore.shibumi.state/runtime" as SuiteRuntime
import "../hancore.shibumi.state/lib/presentation" as Presentation

Ui.Panel {
  id: root

  moduleName: "hancore.shibumi.gpu"
  manageIpc: false
  Presentation.HostTokens { id: hostTokens; bar: root.bar; serviceShell: suiteShell }
  SuiteRuntime.HostShell { id: suiteShell; host: root.bar ? root.bar.shell : null }
  readonly property var hostShell: suiteShell
  readonly property var cpuService: hostShell
    && typeof hostShell.serviceFor === "function"
    ? hostShell.serviceFor("hancore.shibumi.cpu") : null
  readonly property var gpu: cpuService ? cpuService.gpu : null
  readonly property var stateService: hostShell
    && typeof hostShell.serviceFor === "function"
    ? hostShell.serviceFor("hancore.shibumi.state") : null
  property string hostGroupId: ""
  readonly property string stateGroupId: hostGroupId !== ""
    ? hostGroupId : "G17"
  readonly property string configuredDeviceId: String(
    setting("device", "auto"))
  readonly property var availableGpus: gpu && Array.isArray(gpu.devices)
    ? gpu.devices : []
  readonly property var automaticGpu: gpu ? gpu.defaultDevice : null
  readonly property var configuredGpu: configuredDeviceId === "auto"
    ? automaticGpu : gpuForDevice(configuredDeviceId)
  readonly property var selectedGpu: configuredGpu || automaticGpu
  readonly property bool configuredDeviceMissing:
    configuredDeviceId !== "auto" && configuredGpu === null
  readonly property string selectedDeviceId: selectedGpu
    && selectedGpu.id !== undefined ? String(selectedGpu.id) : "auto"
  readonly property string selectedLabel: selectedGpu
    ? String(selectedGpu.name || selectedGpu.driverName || "GPU") : "GPU"
  readonly property var tokens: bar && "visualTokens" in bar
    && bar.visualTokens ? bar.visualTokens : hostTokens
  readonly property color widgetInk: tokens
    && typeof tokens.widgetContentColor === "function"
    ? tokens.widgetContentColor(settings,
      bar ? bar.urgent : Commons.Color.accent)
    : (bar ? bar.urgent : Commons.Color.accent)
  readonly property string displayMode: String(
    setting("displayMode", setting("compact", false) ? "icon" : "full"))
  readonly property bool telemetryAvailable:
    root.selectedGpu && root.selectedGpu.available === true
  property var acquiredGpu: null
  readonly property bool panelLoaded: panelLoader.status === Loader.Ready
  readonly property var panelItem: panelLoader.item

  function lightTag() {
    if (!telemetryAvailable) return [0xF08AE, 'GPU telemetry unavailable']
    const parts = []
    if (selectedGpu.utilization >= 0) parts.push(selectedGpu.utilization + '%')
    if (selectedGpu.temperatureC > 0) parts.push(selectedGpu.temperatureC + '°C')
    return [0xF08AE, selectedLabel, parts.join(' · ')]
  }
  readonly property var sign: tokens.signFor?.(root) ?? null
  implicitWidth: surface.implicitWidth
  implicitHeight: sign ? sign.lightRow.height : bar ? bar.barSize : 28
  // Activation is a layout choice, not a hardware-capability probe. Keep the
  // widget visible on unsupported/iGPU-only hosts and communicate that the
  // metric is unavailable instead of silently rendering a 0x0 active slot.
  visible: true

  function gpuForDevice(deviceId) {
    const target = String(deviceId || "")
    for (let index = 0; index < availableGpus.length; index++) {
      if (String(availableGpus[index].id || "") === target)
        return availableGpus[index]
    }
    return null
  }

  function gpuDeviceAvailable(deviceId) {
    const target = String(deviceId || "")
    return target === "auto" || gpuForDevice(target) !== null
  }

  function setGpuDevice(deviceId) {
    const target = String(deviceId || "")
    if (!gpuDeviceAvailable(target)) return false
    return stateService && typeof stateService.setGroupSetting === "function"
      ? stateService.setGroupSetting(stateGroupId, "device", target) : false
  }

  function syncGpuOwner() {
    if (acquiredGpu === gpu) return
    if (acquiredGpu) acquiredGpu.release()
    acquiredGpu = gpu
    if (acquiredGpu) acquiredGpu.acquire()
  }

  function syncPanelLoader() {
    if (!opened) {
      panelLoader.source = ""
      return
    }
    panelLoader.setSource(Qt.resolvedUrl("GpuPanel.qml"), {
      anchorItem: surface,
      bar: Qt.binding(function() { return root.bar }),
      ownerWidget: root,
      gpuTelemetry: Qt.binding(function() { return root.gpu })
    })
  }

  onGpuChanged: syncGpuOwner()
  onOpenedChanged: syncPanelLoader()
  Component.onCompleted: syncGpuOwner()
  Component.onDestruction: if (acquiredGpu) acquiredGpu.release()

  Item {
    id: surface
    anchors.centerIn: parent
    implicitWidth: root.sign ? root.sign.hitWidth : content.implicitWidth + 2 * root.tokens.pillPaddingX
    implicitHeight: root.sign ? root.height : root.tokens ? root.tokens.slotHeight : 28
    width: implicitWidth
    height: implicitHeight

    Loader {
      active: !!root.sign && !root.sign.m.paper
      z: 1
      anchors.fill: parent
      sourceComponent: Presentation.LightMeter {
        sign: root.sign
        open: root.opened
        fraction: root.telemetryAvailable ? root.selectedGpu.utilization / 100 : 0
      }
    }

    Loader {
      active: !!root.sign?.m.paper; anchors.fill: parent
      sourceComponent: Presentation.PaperSign { provider: root; number: root.telemetryAvailable ? root.selectedGpu.utilization : -1 }
    }
    Presentation.PillSurface {
      visible: !root.sign
      tokenSource: root.tokens
      bar: root.bar
      settings: root.settings
      v1AppearanceEnabled: true
      anchors.fill: parent
      anchors.topMargin: Math.round(
        (parent.height - root.tokens.pillHeight) / 2)
      anchors.bottomMargin: Math.round(
        (parent.height - root.tokens.pillHeight) / 2)
    }

    Presentation.InkRow {
      visible: !root.sign
      inkGap: root.tokens.inkSpacing ? root.tokens.contentGap : -1
      id: content
      optical: !root.bar || !root.bar.vertical
      anchors.centerIn: parent
      spacing: root.tokens.compactGap

      Item {
        visible: root.displayMode !== "text"
        anchors.verticalCenter: parent.verticalCenter
        width: Commons.Style.space(20)
        height: Commons.Style.space(14)
        readonly property real inkLeft: gpuGlyph.inkLeft
        readonly property real inkRight: gpuGlyph.inkRight

        Presentation.BarGlyph {
          id: gpuGlyph
          anchors.fill: parent
          text: "󰢮"
          font.family: Commons.Style.font.family
          color: root.widgetInk
        }
      }

      Presentation.IconText {
        barText: true
        visible: root.displayMode !== "icon"
        anchors.verticalCenter: parent.verticalCenter
        text: !root.sign && root.telemetryAvailable && root.selectedGpu.utilization >= 0
          ? String(Math.min(100, root.selectedGpu.utilization)).padStart(2, "0") + "%"
          : "--"
        color: root.widgetInk
        font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
        font.pixelSize: root.tokens.labelSize
        renderType: Text.NativeRendering
      }
    }

    Presentation.BarMouseArea {
      bar: root.bar
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onEntered: if (root.bar && root.gpu)
        root.bar.showTooltip(surface,
          root.telemetryAvailable
            ? root.selectedLabel + " · " + (root.selectedGpu.utilization >= 0
                ? root.selectedGpu.utilization + "%" : "--") + " · "
              + (root.selectedGpu.temperatureC > 0 ? root.selectedGpu.temperatureC + "°C" : "--")
            : "GPU telemetry unavailable")
      onExited: if (root.bar) root.bar.hideTooltip(surface)
      onActivated: { if (root.bar) root.bar.hideTooltip(surface); root.toggle() }
    }
  }

  Loader { id: panelLoader }
}
