pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons as Commons
import qs.Ui as Ui
import "../hancore.shibumi.state/lib/presentation" as Presentation

ShibumiPanel {
  id: panel

  required property var ownerWidget
  required property var powerService
  readonly property var powerState: powerService || ({ percent: 0, batteryStatus: "",
    timeText: "", charging: false, batteryHealthText: "", batteryId: "",
    changeRate: 0, batteryInfo: ({}) })
  readonly property var info: powerState.batteryInfo
  readonly property var pack: powerState.pack || ({ size: info.size, threshold: info.threshold, limit: 0 })
  readonly property bool limited: powerState.charging && pack.limit > 0
  readonly property string family: bar ? bar.fontFamily : Commons.Style.font.family

  owner: ownerWidget
  open: ownerWidget.opened && !!powerService && powerService.hasBattery
  focusTarget: keyCatcher
  padding: 12
  contentWidth: fittedContentWidth(320)
  contentHeight: fittedContentHeight(column.implicitHeight)

  Ui.PanelKeyCatcher {
    id: keyCatcher
    anchors.fill: parent
    onCloseRequested: panel.ownerWidget.close()
    onTabRequested: function(direction) { panel.ownerWidget.switchPanel(direction) }

    Column {
      id: column
      width: parent.width
      spacing: Commons.Style.space(8)

      Presentation.PanelHead {
        id: head
        panel: panel
        iconFamily: panel.family
        icon: panel.powerState.charging ? "󰂄" : "󰁹"
        title: "Battery"
        status: panel.powerState.batteryStatus
        value: panel.powerState.percent + "%"
      }
      Rectangle { width: parent.width; height: 1; color: panel.dividerColor }

      Row {
        x: -head.bearing
        width: parent.width - x; spacing: Commons.Style.space(18)
        BatteryRing {
          id: batteryRing
          anchors.verticalCenter: parent.verticalCenter
          percent: panel.powerState.percent
          charging: panel.powerState.charging && panel.info.state !== "holding"
          foreground: panel.controlForeground; accent: panel.controlAccent
          panelOpen: panel.open; waves: true
        }
        Column {
          width: parent.width - batteryRing.width - parent.spacing
          anchors.verticalCenter: parent.verticalCenter
          BatteryStat {
            label: panel.limited ? "Time to limit" : panel.powerState.charging ? "Time to full" : "Time left"
            value: panel.limited ? panel.pack.eta : panel.powerState.timeText
          }
          BatteryStat {
            label: panel.powerState.charging ? "Charge rate" : "Power draw"
            value: panel.powerState.changeRate > 0 ? panel.powerState.changeRate.toFixed(1) + " W" : ""
          }
          BatteryStat { label: panel.pack.partial ? "Energy now" : "Energy"; value: panel.pack.energy || "" }
          BatteryStat {
            label: panel.info.multiple && panel.powerState.batteryId ? "Health (" + panel.powerState.batteryId + ")" : "Health"
            value: parseFloat(panel.powerState.batteryHealthText) > 0 ? panel.powerState.batteryHealthText : ""
          }
          BatteryStat { label: "Charge cycles"; value: Number(panel.info.cycles) > 0 ? panel.info.cycles : "" }
          BatteryStat { label: "Charge limit"; value: panel.pack.threshold || "" }
          BatteryStat { label: "Temperature"; value: panel.pack.temperature || "" }
          BatteryStat { label: "Battery size"; value: panel.pack.energy ? "" : panel.pack.size || "" }
        }
      }
      Rectangle { width: parent.width; height: 1; color: panel.dividerColor }

      Rectangle {
        width: parent.width
        height: 28
        radius: panel.lightHost ? Commons.Style.space(6) : panel.renderedSurfaceRadius
        color: btopMouse.containsMouse && panel.bar
          ? Qt.lighter(panel.bar.urgent, 1.08)
          : panel.bar ? panel.bar.urgent : Commons.Color.accent
        Text {
          anchors.centerIn: parent
          text: "Open btop"
          color: panel.bar ? panel.bar.background : Commons.Color.background
          font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
          font.pixelSize: 11
          renderType: Text.NativeRendering
        }
        MouseArea {
          id: btopMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            panel.ownerWidget.close()
            panel.ownerWidget.openSystemMonitor()
          }
        }
      }
    }
  }

  component BatteryStat: Item {
    required property string label
    required property string value
    visible: value !== ""
    width: parent.width; height: Commons.Style.space(18)
    readonly property int columnSpacing: Commons.Style.space(4)
    Presentation.PanelGlyph {
      width: (parent.width - parent.columnSpacing) / 2
      height: parent.height; text: parent.label.toUpperCase(); color: panel.controlMutedHigh
      font.family: panel.family; font.pixelSize: Commons.Style.font.caption
      textFormat: Text.PlainText; elide: Text.ElideRight
    }
    Presentation.PanelGlyph {
      anchors.right: parent.right; height: parent.height; inkAlignment: Text.AlignRight
      text: parent.value; color: panel.controlForeground
      font.family: panel.family; textFormat: Text.PlainText
    }
  }
}
