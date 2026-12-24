pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons as Commons
import qs.Ui as Ui
import "../hancore.shibumi.state/runtime" as SuiteRuntime
import "../hancore.shibumi.state/lib/presentation" as Presentation

Ui.Panel {
  id: root

  moduleName: "hancore.shibumi.cpu"
  manageIpc: false
  Presentation.HostTokens { id: hostTokens; bar: root.bar; serviceShell: suiteShell }
  SuiteRuntime.HostShell { id: suiteShell; host: root.bar ? root.bar.shell : null }
  readonly property var hostShell: suiteShell
  readonly property var telemetryService: hostShell
    && typeof hostShell.serviceFor === "function"
    ? hostShell.serviceFor("hancore.shibumi.telemetry") : null
  readonly property var cpuService: hostShell
    && typeof hostShell.serviceFor === "function"
    ? hostShell.serviceFor("hancore.shibumi.cpu") : null
  readonly property var telemetry: telemetryService
    ? telemetryService.system : null
  readonly property var tokens: bar && "visualTokens" in bar
    && bar.visualTokens ? bar.visualTokens : hostTokens
  // V1 exposes fill-only appearance controls. Ignore any stale hidden V2
  // surface mode so the selected color owns the native CPU pill interior.
  readonly property var effectiveAppearanceSettings: {
    const source = settings || ({})
    if (tokens && tokens.v2Shell === true) return source
    const effective = {}
    for (const key in source) effective[key] = source[key]
    effective.colorMode = "fill"
    effective.widgetBorder = false
    return effective
  }
  readonly property color widgetInk: tokens
    && typeof tokens.widgetContentColor === "function"
    ? tokens.widgetContentColor(effectiveAppearanceSettings,
      bar ? bar.urgent : Commons.Color.accent)
    : (bar ? bar.urgent : Commons.Color.accent)
  readonly property var gpuTelemetry: cpuService ? cpuService.gpu : null
  readonly property bool iconOnly: tokens.v2Shell !== true
    && setting("displayMode", "full") === "icon-only"
  readonly property string displayMode: iconOnly ? "icon" : String(
    setting("displayMode", setting("compact", false) ? "icon" : "full"))
  readonly property bool compact: displayMode === "icon"
  readonly property bool percentageVisible: !iconOnly
    && (displayMode !== "icon" || tokens.v2Shell !== true)
  readonly property bool v1CustomFillActive: cpuPill.v1CustomFill
  readonly property color renderedPillFillColor: cpuPill.renderedFillColor
  readonly property real renderedPillFillOpacity: cpuPill.v1FillOpacity
  readonly property int percent: telemetry ? telemetry.cpuPercent : 0
  readonly property var history: telemetry ? telemetry.cpuHistory.slice(-30) : []
  property url panelSource: Qt.resolvedUrl("CpuPanel.qml")
  property var acquiredTelemetry: null
  readonly property var panelItem: panelLoader.item

  function lightTag() { return [0xF0EE0, 'Processor', percent + '%'] }
  readonly property var sign: tokens.signFor?.(root) ?? null
  implicitWidth: cpuSurface.implicitWidth
  implicitHeight: sign ? sign.lightRow.height : bar ? bar.barSize : 28

  function syncTelemetryOwner() {
    if (acquiredTelemetry === telemetry) return
    if (acquiredTelemetry) acquiredTelemetry.release("cpu")
    acquiredTelemetry = telemetry
    if (acquiredTelemetry) acquiredTelemetry.acquire("cpu")
  }

  function syncPanelLoader() {
    if (!opened) {
      panelLoader.source = ""
      return
    }
    panelLoader.setSource(panelSource, {
      anchorItem: cpuSurface,
      bar: Qt.binding(function() { return root.bar }),
      ownerWidget: root,
      systemTelemetry: Qt.binding(function() { return root.telemetry }),
      thermalTelemetry: Qt.binding(function() { return root.telemetryService?.thermal ?? null }),
      gpuTelemetry: Qt.binding(function() { return root.gpuTelemetry })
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
  Component.onDestruction: if (acquiredTelemetry) acquiredTelemetry.release("cpu")

  Item {
    id: cpuSurface

    anchors.centerIn: parent
    implicitWidth: root.sign ? root.sign.hitWidth : content.implicitWidth + 2 * root.tokens.pillPaddingX
    implicitHeight: root.sign ? root.height : root.tokens ? root.tokens.slotHeight : 28
    width: implicitWidth
    height: implicitHeight

  Presentation.PillSurface {
    id: cpuPill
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
      onEntered: if (root.bar) root.bar.showTooltip(cpuSurface, root.percent + "%")
      onExited: if (root.bar) root.bar.hideTooltip(cpuSurface)
      onActivated: {
        if (root.bar) root.bar.hideTooltip(cpuSurface)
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
      spacing: root.displayMode === "full" && root.tokens.v2Shell !== true
        ? root.tokens.contentGap : root.tokens.compactGap

      Presentation.IconText {
        barText: true
        visible: root.displayMode === "full" && root.tokens.v2Shell !== true
        anchors.verticalCenter: parent.verticalCenter
        text: "CPU"
        color: Qt.rgba(root.widgetInk.r, root.widgetInk.g,
          root.widgetInk.b, root.tokens.glassLabelAlpha || 0.68)
        font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
        font.pixelSize: root.tokens.labelSize
        font.letterSpacing: 0.5
        renderType: Text.NativeRendering
      }

      CpuWave {
        visible: root.displayMode === "full" && root.tokens.v2Shell !== true
        anchors.verticalCenter: parent.verticalCenter
        history: root.history
        accent: root.widgetInk
      }

      Presentation.BarGlyph {
        visible: root.displayMode === "icon"
          || (root.tokens.v2Shell === true && root.displayMode === "full")
        anchors.verticalCenter: parent.verticalCenter
        text: "planner_review"
        optical: true
        color: root.widgetInk
        font.pixelSize: root.tokens.iconSize
        font.weight: Font.DemiBold
        fill: 1
      }

      Presentation.IconText {
        barText: true
        // V1 Compact is the reference CPU glyph plus its live percentage,
        // not a generic icon-only mode. V2 retains its independent icon mode.
        visible: root.percentageVisible
        anchors.verticalCenter: parent.verticalCenter
        text: String(root.percent).padStart(2, "0") + "%"
        color: root.widgetInk
        font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
        font.pixelSize: root.tokens.labelSize
        renderType: Text.NativeRendering
      }
    }
  }

  Component { id: paper; Presentation.PaperSign { provider: root; number: root.telemetry?.cpuHistory?.length ? root.percent : -1 } }
  Component {
    id: meter
    Presentation.LightMeter { sign: root.sign; open: root.opened; fraction: root.percent / 100 }
  }
}
