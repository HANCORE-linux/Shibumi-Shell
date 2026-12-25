pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons as Commons
import qs.Ui as Ui
import "../hancore.shibumi.state/lib/presentation" as Presentation

ShibumiPanel {
  id: panel

  required property var ownerWidget
  required property var telemetry
  readonly property var sourceOptions: [
    { id: "cpu", label: "CPU" },
    { id: "core", label: "CORE" },
    { id: "gpu", label: "GPU" },
    { id: "nvme", label: "NVME" },
    { id: "memory", label: "RAM" }
  ]
  property int unitCursor: -1

  function moveUnitCursor(direction) {
    const step = Number(direction || 0)
    if (step === 0) return false
    if (unitCursor < 0) unitCursor = step > 0 ? 0 : 1
    else unitCursor = Math.max(0, Math.min(1, unitCursor + step))
    return true
  }

  function activateUnitCursor() {
    if (unitCursor < 0) return false
    return ownerWidget.setTemperatureUnit(
      unitCursor === 0 ? "metric" : "imperial")
  }

  owner: ownerWidget
  open: ownerWidget.opened
  focusTarget: keyCatcher
  padding: 12
  contentWidth: fittedContentWidth(320)
  contentHeight: fittedContentHeight(content.implicitHeight)

  Ui.PanelKeyCatcher {
    Keys.forwardTo: [panel.activationFilter]
    id: keyCatcher
    anchors.fill: parent
    onCloseRequested: panel.ownerWidget.close()
    onMoveRequested: function(dx, _dy) {
      if (dx !== 0) panel.moveUnitCursor(dx)
    }
    onActivateRequested: panel.activateUnitCursor()
    onTextKey: function(text) {
      const key = String(text || "").toLowerCase()
      if (key !== "c" && key !== "f") return
      panel.unitCursor = -1
      panel.ownerWidget.setTemperatureUnit(key === "c" ? "metric" : "imperial")
    }
    onTabRequested: function(direction) {
      panel.unitCursor = -1
      panel.ownerWidget.switchPanel(direction)
    }

    Column {
      id: content
      width: parent.width
      spacing: Commons.Style.space(9)

      Presentation.PanelHead {
        id: head
        panel: panel; icon: "󰔏"; iconFamily: panel.bar.fontFamily
        title: "Thermals"
        status: "Bar sensor: " + (panel.sourceOptions.find(s => s.id === panel.ownerWidget.selectedSource)?.label || "CPU")
        value: panel.ownerWidget.temperatureC > 0
          ? panel.ownerWidget.temperatureText(panel.ownerWidget.temperatureC) : "—"
        Presentation.PanelAction {
          panel: panel; width: height
          readonly property bool imperial: panel.ownerWidget.temperatureUnit === "imperial"
          current: panel.unitCursor >= 0
          label: (current ? panel.unitCursor === 1 : imperial) ? "°F" : "°C"
          Accessible.description: "Switch temperature unit"
          onClicked: {
            panel.unitCursor = -1
            panel.ownerWidget.setTemperatureUnit(imperial ? "metric" : "imperial")
          }
        }
      }

      Rectangle {
        width: parent.width
        height: 1
        color: panel.controlBorderColor
      }

      Row {
        width: parent.width; height: temperatureRing.height; spacing: Commons.Style.space(16)
        WaterRing {
          id: temperatureRing
          // Celsius, not the selected display unit, defines the clamped 0–100 scale.
          percent: panel.ownerWidget.temperatureC
          foreground: panel.controlForeground; accent: panel.controlAccent
          panelOpen: panel.open; bubbles: true
        }
        Column {
          width: parent.width - temperatureRing.width - parent.spacing
          anchors.verticalCenter: parent.verticalCenter; spacing: Commons.Style.space(8)
          Text {
            text: "BAR SENSOR"; color: panel.controlMutedHigh
            font.family: panel.bar.fontFamily; font.pixelSize: Commons.Style.font.caption
          }
          Row {
            width: parent.width; spacing: Commons.Style.space(4)
            Repeater {
              model: panel.sourceOptions
              delegate: Presentation.PanelAction {
                required property var modelData
                panel: panel
                width: (parent.width - parent.spacing * 4) / 5
                label: modelData.label
                current: panel.ownerWidget.selectedSource === modelData.id
                enabled: !!panel.telemetry?.sourceAvailable(modelData.id)
                Accessible.checkable: true
                Accessible.checked: current
                onClicked: panel.ownerWidget.setTemperatureSource(modelData.id)
              }
            }
          }
        }
      }

      Rectangle {
        width: parent.width
        height: 1
        color: panel.controlBorderColor
      }

      Repeater {
        model: panel.telemetry ? panel.telemetry.temperatures : []

        delegate: Row {
          required property var modelData
          width: parent.width

          Text {
            width: parent.width * 0.7
            text: modelData.label
            leftPadding: -head.bearing; textFormat: Text.PlainText
            color: panel.bar.foreground
            opacity: panel.labelOpacity(.68)
            elide: Text.ElideRight
            font.family: panel.bar.fontFamily
            font.pixelSize: Commons.Style.font.body
          }

          Presentation.PanelGlyph {
            width: parent.width * 0.3
            inkAlignment: Text.AlignRight
            text: panel.ownerWidget.temperatureText(modelData.temperatureC)
            color: panel.bar.urgent
            font.family: panel.bar.fontFamily
            font.pixelSize: Commons.Style.font.body
          }
        }
      }

      Text {
        visible: !panel.telemetry
          || panel.telemetry.temperatures.length === 0
        width: parent.width
        text: "No readable hardware sensors"
        color: panel.bar.foreground
        opacity: panel.labelOpacity(.5)
        horizontalAlignment: Text.AlignHCenter
        font.family: panel.bar.fontFamily
        font.pixelSize: Commons.Style.font.body
      }
    }
  }
}
