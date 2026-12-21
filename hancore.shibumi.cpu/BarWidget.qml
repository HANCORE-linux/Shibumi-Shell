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
  // Presentation latch survives lazy panel recreation, but not owner replacement.
  property bool gpuActivitySeen: false
  onGpuTelemetryChanged: gpuActivitySeen = !!gpuTelemetry && gpuTelemetry.utilization > 0
  Connections {
    target: root.gpuTelemetry
    function onUtilizationChanged() { if (root.gpuTelemetry.utilization > 0) root.gpuActivitySeen = true }
  }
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
  readonly property var history: telemetry ? telemetry.cpuHistory : []
  property url panelSource: Qt.resolvedUrl("CpuPanel.qml")
  property var acquiredTelemetry: null
  readonly property var panelItem: panelLoader.item

  implicitWidth: bar && bar.vertical ? bar.barSize : cpuSurface.implicitWidth
  implicitHeight: bar && bar.vertical ? cpuSurface.implicitHeight : bar ? bar.barSize : 28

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
    implicitWidth: root.bar && root.bar.vertical
      ? root.bar.barSize
      : content.implicitWidth + 2 * root.tokens.pillPaddingX
    implicitHeight: root.bar && root.bar.vertical
      ? content.implicitHeight + Commons.Style.space(10)
      : root.tokens ? root.tokens.slotHeight : 28
    width: implicitWidth
    height: implicitHeight

  Presentation.PillSurface {
    id: cpuPill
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
      anchors.centerIn: parent
      sourceComponent: root.bar && root.bar.vertical ? verticalContent : horizontalContent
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
          root.widgetInk.b, 0.68)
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

  Component {
    id: verticalContent

    Column {
      spacing: Commons.Style.space(2)

      Presentation.BarGlyph {
        visible: root.iconOnly
        anchors.horizontalCenter: parent.horizontalCenter
        text: "planner_review"
        color: root.widgetInk
        font.pixelSize: root.tokens.iconSize
      }

      Text {
        visible: !root.iconOnly
        anchors.horizontalCenter: parent.horizontalCenter
        text: "CPU"
        color: Qt.rgba(root.widgetInk.r, root.widgetInk.g,
          root.widgetInk.b, 0.68)
        font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
        font.pixelSize: Commons.Style.font.caption
        renderType: Text.NativeRendering
      }

      Text {
        visible: !root.iconOnly
        anchors.horizontalCenter: parent.horizontalCenter
        text: String(root.percent).padStart(2, "0") + "%"
        color: root.widgetInk
        font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
        font.pixelSize: Commons.Style.font.caption
        renderType: Text.NativeRendering
      }
    }
  }
}
