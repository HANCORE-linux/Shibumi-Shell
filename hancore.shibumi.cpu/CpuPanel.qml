pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons as Commons
import qs.Ui as Ui
import "../hancore.shibumi.state/lib/presentation" as Presentation

ShibumiPanel {
  id: panel

  required property var ownerWidget
  required property var systemTelemetry
  required property var gpuTelemetry
  property var thermalTelemetry: null
  readonly property string cpuModelText: systemTelemetry?.cpuModel || ""
  readonly property int temperature: thermalTelemetry?.cpuTemperatureC ?? 0
  readonly property int cores: systemTelemetry?.cpuCores ?? 0
  readonly property var threads: open && systemTelemetry ? systemTelemetry.threadUsage : []
  readonly property var windows: [1, 3, 5, 10]
  property int windowIndex: 2
  readonly property int minutes: windows[windowIndex]
  readonly property int samples: minutes * 60000 / (systemTelemetry?.intervalMs ?? 2000)
  readonly property var usage: open && systemTelemetry ? systemTelemetry.cpuHistory.slice(-samples) : []
  readonly property string family: bar ? bar.fontFamily : Commons.Style.font.family

  function uptime(minutes) {
    if (!(minutes >= 0)) return "—"
    const hours = Math.floor(minutes / 60)
    if (hours >= 24) return Math.floor(hours / 24) + " d " + hours % 24 + " h"
    return (hours ? hours + " h " : "") + minutes % 60 + " min"
  }
  function summary(values) {
    if (!values.length) return "—"
    const mean = values.reduce((sum, n) => sum + n, 0) / values.length
    return "avg " + Math.round(100 * mean) + "% · peak " + Math.round(100 * Math.max(...values)) + "%"
  }
  readonly property var gpuUsageView: gpuUsage

  owner: ownerWidget
  open: ownerWidget.opened
  focusTarget: keyCatcher
  padding: 12
  contentWidth: fittedContentWidth(320)
  contentHeight: fittedContentHeight(panelColumn.implicitHeight)

  property var acquiredThermal: null
  property var acquiredGpuTelemetry: null
  property var acquiredSystemTelemetry: null
  function openMonitor() {
    const owner = panel.ownerWidget, accepted = panel.ownerWidget.openSystemMonitor()
    if (accepted) owner.close()
    return accepted
  }
  function syncLeases() {
    const system = open ? systemTelemetry : null
    if (acquiredSystemTelemetry !== system) {
      if (acquiredSystemTelemetry) acquiredSystemTelemetry.release("cpuPanel")
      acquiredSystemTelemetry = system
      if (system) system.acquire("cpuPanel")
    }
    const thermal = open ? thermalTelemetry : null
    if (acquiredThermal !== thermal) {
      if (acquiredThermal) acquiredThermal.release()
      acquiredThermal = thermal
      if (thermal) thermal.acquire()
    }
    const next = open ? gpuTelemetry : null
    if (acquiredGpuTelemetry === next) return
    if (acquiredGpuTelemetry) acquiredGpuTelemetry.release()
    acquiredGpuTelemetry = next
    if (acquiredGpuTelemetry) acquiredGpuTelemetry.acquire()
  }
  onThermalTelemetryChanged: syncLeases()
  onGpuTelemetryChanged: syncLeases()
  onSystemTelemetryChanged: syncLeases()
  onOpenChanged: syncLeases()
  Component.onCompleted: syncLeases()
  Component.onDestruction: {
    if (acquiredThermal) acquiredThermal.release()
    if (acquiredGpuTelemetry) acquiredGpuTelemetry.release()
    if (acquiredSystemTelemetry) acquiredSystemTelemetry.release("cpuPanel")
  }

  Ui.PanelKeyCatcher {
    id: keyCatcher
    anchors.fill: parent
    onCloseRequested: panel.ownerWidget.close()
    onTabRequested: function(direction) { panel.ownerWidget.switchPanel(direction) }

    Column {
      id: panelColumn
      width: parent.width
      spacing: 8

      Presentation.PanelHead {
        id: head
        panel: panel; iconFamily: panel.family; icon: "󰻠"
        title: panel.cpuModelText || "CPU"
        status: [panel.cores ? panel.cores + (panel.cores === 1 ? " core" : " cores") : "",
          panel.threads.length ? panel.threads.length + (panel.threads.length === 1 ? " thread" : " threads") : ""]
          .filter(Boolean).join(" · ")
        value: panel.systemTelemetry ? cpuRing.percent + "%" : "—"
      }
      Divider {}

      Row {
        width: parent.width
        height: cpuDial.height
        spacing: Commons.Style.space(16)

        Item {
          id: cpuDial
          width: Commons.Style.space(80); height: width
          WaterRing {
            id: gpuUsage
            anchors.fill: parent
            visible: panel.gpuTelemetry && panel.gpuTelemetry.available
              && panel.gpuTelemetry.utilization >= 0
            percent: panel.gpuTelemetry ? panel.gpuTelemetry.utilization : 0
            readonly property color panelBackground: panel.surfaceOverrideEnabled ? panel.surfaceColorOverride
              : panel.shibumiTokens ? panel.shibumiTokens.panelBackground : Commons.Color.popups.background
            readonly property bool lightSurface: panelBackground.hslLightness > panel.controlForeground.hslLightness
            readonly property color lightTone: lightSurface ? panelBackground : panel.controlForeground
            foreground: panel.controlForeground
            accent: Qt.tint(panel.controlAccent, Qt.rgba(lightTone.r, lightTone.g, lightTone.b, lightSurface ? 0.78 : 0.55))
            waterOpacity: 0.65
            holeRatio: 0.78; phaseOffset: Math.PI; progressArc: false
            panelOpen: panel.open && visible
          }
          CpuRing {
            id: cpuRing
            anchors.centerIn: parent
            width: gpuUsage.visible ? Commons.Style.space(48) : parent.width
            height: width
            percent: panel.systemTelemetry ? panel.systemTelemetry.cpuPercent : 0
            foreground: panel.bar ? panel.bar.foreground : Commons.Color.foreground
            accent: panel.bar ? panel.bar.urgent : Commons.Color.accent
            water: true; panelOpen: panel.open; outlined: !gpuUsage.visible
          }
          Text {
            visible: gpuUsage.visible
            anchors.centerIn: parent; text: "CPU"
            color: panel.controlForeground; font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
            font.pixelSize: Commons.Style.font.caption; renderType: Text.NativeRendering
          }
          Text {
            visible: gpuUsage.visible
            anchors.horizontalCenter: parent.horizontalCenter; y: Commons.Style.space(3)
            text: "GPU"; color: panel.controlMutedHigh
            font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
            font.pixelSize: Commons.Style.font.caption; renderType: Text.NativeRendering
          }
        }

        Grid {
          width: parent.width - cpuDial.width - parent.spacing
          anchors.verticalCenter: parent.verticalCenter
          columns: 2; columnSpacing: Commons.Style.space(8); rowSpacing: Commons.Style.space(8)
          Presentation.PanelStat {
            panel: panel; label: "Temperature"
            value: panel.temperature > 0 ? panel.temperature + "°C" : "—"
          }
          Presentation.PanelStat {
            panel: panel; label: "Clock"
            value: panel.systemTelemetry?.clockMHz > 0 ? (panel.systemTelemetry.clockMHz / 1000).toFixed(1) + " GHz" : "—"
          }
          Presentation.PanelStat { panel: panel; label: "GPU"; value: gpuUsage.visible ? gpuUsage.percent + "%" : "—" }
          Presentation.PanelStat { panel: panel; label: "Uptime"; value: panel.uptime(panel.systemTelemetry?.uptimeMinutes) }
        }
      }

      Divider {}
      Item {
        width: parent.width; height: selector.height
        Caption { text: "USAGE"; font.letterSpacing: 1 }
        Presentation.PanelSelection {
          id: selector
          anchors.right: parent.right
          panel: panel
          labels: panel.windows.map(n => n + "m")
          accessibleLabels: panel.windows.map(n => n + " m")
          currentIndex: panel.windowIndex
          onIndexSelected: index => panel.windowIndex = index
        }
      }
      Plot {
        height: Commons.Style.space(44)
        values: panel.usage
        onPaint: {
          if (!panel.open) return
          const ctx = getContext("2d")
          ctx.clearRect(0, 0, width, height)
          if (!values.length) return
          const step = width / (panel.samples - 1), left = width - (values.length - 1) * step
          ctx.beginPath()
          for (let i = 0; i < values.length; i++) {
            const y = height - 1 - values[i] * (height - 2)
            if (i) ctx.lineTo(left + i * step, y)
            else { ctx.moveTo(left - 1, y); ctx.lineTo(left, y) }
          }
          ctx.strokeStyle = ink; ctx.lineWidth = 1.25; ctx.stroke()
          ctx.lineTo(width, height); ctx.lineTo(left, height); ctx.closePath()
          const fill = ctx.createLinearGradient(0, height, 0, 0)
          fill.addColorStop(0, Qt.rgba(ink.r, ink.g, ink.b, 0.08))
          fill.addColorStop(1, Qt.rgba(ink.r, ink.g, ink.b, 0.5))
          ctx.fillStyle = fill; ctx.fill()
        }
      }
      Item {
        width: parent.width; height: Commons.Style.space(14)
        Caption { x: -head.bearing; text: "−" + panel.minutes + " min" }
        Caption { anchors.horizontalCenter: parent.horizontalCenter; text: panel.summary(panel.usage) }
        Caption { anchors.right: parent.right; text: "now" }
      }
      Divider {}
      Item {
        width: parent.width; height: Commons.Style.space(14)
        Caption { text: "THREADS"; font.letterSpacing: 1 }
        Caption { anchors.right: parent.right; text: panel.threads.length || "—" }
      }
      Plot {
        height: Commons.Style.space(30)
        values: panel.threads
        onPaint: {
          if (!panel.open) return
          const ctx = getContext("2d"), count = values.length
          ctx.clearRect(0, 0, width, height)
          if (!count) return
          const gap = Math.min(2, width / count / 3), middle = count % 2 ? 0 : 2 * gap
          const step = (width + gap - middle) / count
          for (let i = 0; i < count; i++) {
            const h = Math.max(2, height * values[i])
            ctx.fillStyle = values[i] < 0 ? panel.controlMuted : ink
            ctx.fillRect(i * step + (i >= count / 2 ? middle : 0), height - h, step - gap, h)
          }
        }
      }
      Divider {}

      Rectangle {
        width: parent.width
        height: 28
        radius: panel.lightHost ? Commons.Style.space(6) : panel.renderedSurfaceRadius
        color: monitorMouse.containsMouse
          ? panel.controlPrimaryHoverColor
          : panel.bar ? panel.bar.urgent : Commons.Color.accent

        Behavior on color { ColorAnimation { duration: 120 } }

        Text {
          anchors.centerIn: parent
          text: "Open btop"
          color: panel.bar ? panel.bar.background : Commons.Color.background
          font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
          font.pixelSize: 11
          renderType: Text.NativeRendering
        }

        MouseArea {
          id: monitorMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: panel.openMonitor()
        }
      }
    }
  }

  component Divider: Rectangle { width: parent.width; height: 1; color: panel.dividerColor }
  component Caption: Text {
    anchors.verticalCenter: parent.verticalCenter
    color: panel.controlMutedHigh; font.family: panel.family; font.pixelSize: Commons.Style.font.caption
    textFormat: Text.PlainText; renderType: Text.NativeRendering
  }
  component Plot: Canvas {
    required property var values
    readonly property color ink: panel.controlAccent
    width: parent.width
    onValuesChanged: if (panel.open) requestPaint()
    onInkChanged: if (panel.open) requestPaint()
    onVisibleChanged: if (visible && panel.open) requestPaint()
  }

}
