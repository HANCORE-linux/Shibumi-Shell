pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons as Commons
import qs.Ui as Ui
import "../hancore.shibumi.state/runtime" as SuiteRuntime
import "../hancore.shibumi.state/lib/presentation" as Presentation

Ui.Panel {
  id: root

  moduleName: "hancore.shibumi.memory"
  manageIpc: false
  Presentation.HostTokens { id: hostTokens; bar: root.bar; serviceShell: suiteShell }
  SuiteRuntime.HostShell { id: suiteShell; host: root.bar ? root.bar.shell : null }
  readonly property var hostShell: suiteShell
  readonly property var telemetryService: hostShell
    && typeof hostShell.serviceFor === "function"
    ? hostShell.serviceFor("hancore.shibumi.telemetry") : null
  readonly property var telemetry: telemetryService
    ? telemetryService.system : null
  readonly property var tokens: bar && "visualTokens" in bar
    && bar.visualTokens ? bar.visualTokens : hostTokens
  readonly property color widgetInk: tokens
    && typeof tokens.widgetContentColor === "function"
    ? tokens.widgetContentColor(settings,
      bar ? bar.urgent : Commons.Color.accent)
    : (bar ? bar.urgent : Commons.Color.accent)
  readonly property bool iconOnly: tokens.v2Shell !== true
    && setting("displayMode", "full") === "icon-only"
  readonly property string displayMode: iconOnly ? "icon" : String(
    setting("displayMode", setting("compact", false) ? "icon" : "full"))
  readonly property bool compact: displayMode === "icon"
  readonly property bool horizontalValueVisible: !iconOnly
    && (displayMode !== "icon" || tokens.v2Shell !== true)
  readonly property int percent: telemetry ? telemetry.memPercent : 0
  readonly property real usedGiB: telemetry ? telemetry.memUsedGiB : 0
  readonly property real totalGiB: telemetry ? telemetry.memTotalGiB : 0
  readonly property string usedLabel: String(Math.round(usedGiB)).padStart(2, "0") + "G"
  readonly property string usageLabel: usedGiB.toFixed(1) + "/" + totalGiB.toFixed(1) + " GiB"
  property url panelSource: Qt.resolvedUrl("MemoryPanel.qml")
  property var acquiredTelemetry: null
  readonly property var panelItem: panelLoader.item

  function lightTag() { return [0xF035B, 'Memory', usageLabel] }
  readonly property var sign: tokens.signFor?.(root) ?? null
  implicitWidth: memorySurface.implicitWidth
  implicitHeight: sign ? sign.lightRow.height : bar ? bar.barSize : 28

  function syncTelemetryOwner() {
    if (acquiredTelemetry === telemetry) return
    if (acquiredTelemetry) acquiredTelemetry.release("memory")
    acquiredTelemetry = telemetry
    if (acquiredTelemetry) acquiredTelemetry.acquire("memory")
  }

  function syncPanelLoader() {
    if (!opened) {
      panelLoader.source = ""
      return
    }
    panelLoader.setSource(panelSource, {
      anchorItem: memorySurface,
      bar: Qt.binding(function() { return root.bar }),
      ownerWidget: root,
      telemetry: Qt.binding(function() { return root.telemetry })
    })
  }

  function openSystemMonitor() {
    if (!bar || typeof bar.run !== "function") return false
    bar.run("omarchy-launch-or-focus-tui btop")
    return true
  }

  onTelemetryChanged: syncTelemetryOwner()
  onOpenedChanged: syncPanelLoader()
  Component.onCompleted: syncTelemetryOwner()
  Component.onDestruction: if (acquiredTelemetry) acquiredTelemetry.release("memory")

  Item {
    id: memorySurface

    anchors.centerIn: parent
    implicitWidth: root.sign ? root.sign.hitWidth : content.implicitWidth + 2 * root.tokens.pillPaddingX
    implicitHeight: root.sign ? root.height : root.tokens ? root.tokens.slotHeight : 28
    width: implicitWidth
    height: implicitHeight

    Presentation.PillSurface {
      visible: !root.sign
      tokenSource: root.tokens
      bar: root.bar
      settings: root.settings
      v1AppearanceEnabled: true
      anchors.fill: parent
      anchors.topMargin: Math.round((parent.height - root.tokens.pillHeight) / 2)
      anchors.bottomMargin: Math.round((parent.height - root.tokens.pillHeight) / 2)
    }

    Loader {
      id: content
      z: root.sign ? 1 : 0
      anchors.centerIn: parent
      sourceComponent: root.sign?.m.paper ? paper : root.sign ? meter : horizontalContent
    }

    Presentation.BarMouseArea {
      bar: root.bar
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onEntered: if (root.bar) root.bar.showTooltip(memorySurface, root.usageLabel)
      onExited: if (root.bar) root.bar.hideTooltip(memorySurface)
      onActivated: {
        if (root.bar) root.bar.hideTooltip(memorySurface)
        root.toggle()
      }
    }
  }

  Loader {
    id: panelLoader
  }

  Component {
    id: horizontalContent

    Presentation.InkRow {
      inkGap: root.tokens.inkSpacing ? root.tokens.contentGap : -1
      optical: false
      spacing: root.displayMode === "full" && root.tokens.v2Shell !== true
        ? root.tokens.contentGap : root.tokens.compactGap

      Presentation.IconText {
        barText: true
        visible: root.displayMode === "full" && root.tokens.v2Shell !== true
        anchors.verticalCenter: parent.verticalCenter
        text: "MEM"
        color: Qt.rgba(root.widgetInk.r, root.widgetInk.g,
          root.widgetInk.b, root.tokens.glassLabelAlpha || 0.68)
        font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
        font.pixelSize: root.tokens.labelSize
        font.letterSpacing: 0.5
        renderType: Text.NativeRendering
      }

      MemoryRing {
        id: memoryGlyph
        readonly property real inkLeft: 1.5 - 1.8 / 2
        readonly property real inkRight: width - inkLeft
        Presentation.BarInk { id: memoryInk; target: memoryGlyph }
        transform: Translate {
          x: memoryInk.enabled ? memoryInk.snapX(0) : 0
          y: memoryInk.enabled ? memoryInk.rectangleY(memoryGlyph.height) : 0
        }
        visible: root.displayMode !== "text"
        anchors.verticalCenter: parent.verticalCenter
        percent: root.percent
        foreground: root.widgetInk
        accent: root.widgetInk
      }

      Presentation.IconText {
        barText: true
        visible: root.horizontalValueVisible
        anchors.verticalCenter: parent.verticalCenter
        text: root.usedLabel
        color: root.widgetInk
        font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
        font.pixelSize: root.tokens.labelSize
        renderType: Text.NativeRendering
      }
    }
  }

  Component { id: paper; Presentation.PaperSign { provider: root; number: root.telemetry?.memTotalMiB > 0 ? root.percent : -1 } }
  Component {
    id: meter
    Presentation.LightMeter { sign: root.sign; open: root.opened; fraction: root.percent / 100 }
  }
}
