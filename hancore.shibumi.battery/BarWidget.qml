pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons as Commons
import qs.Ui as Ui
import "../hancore.shibumi.state/runtime" as SuiteRuntime
import "../hancore.shibumi.state/lib/presentation" as Presentation

Ui.Panel {
  id: root

  moduleName: "hancore.shibumi.battery"
  manageIpc: false
  SuiteRuntime.HostShell { id: suiteShell; host: root.bar ? root.bar.shell : null }
  Presentation.HostTokens { id: hostTokens; bar: root.bar; serviceShell: suiteShell }
  property url panelSource: Qt.resolvedUrl("BatteryPanel.qml")
  property var powerServiceOverride: null

  readonly property var powerService: powerServiceOverride !== null ? powerServiceOverride
    : suiteShell.serviceFor("hancore.shibumi.power-state")
  readonly property var stateService: suiteShell.serviceFor("hancore.shibumi.state")
  readonly property color chargingBoltColor: stateService
    && typeof stateService.paletteColor === "function"
    ? stateService.paletteColor("color01") : Commons.Color.urgent
  readonly property var tokens: bar && "visualTokens" in bar
    && bar.visualTokens ? bar.visualTokens : hostTokens
  readonly property color widgetInk: tokens
    && typeof tokens.widgetContentColor === "function"
    ? tokens.widgetContentColor(settings,
      bar ? bar.urgent : Commons.Color.accent)
    : (bar ? bar.urgent : Commons.Color.accent)
  readonly property bool v1CustomToneActive: !!(tokens
    && tokens.v2Shell !== true
    && typeof tokens.widgetHasFill === "function"
    && tokens.widgetHasFill(settings))
  readonly property color chargingDetailColor: v1CustomToneActive && tokens
    && typeof tokens.widgetFillColor === "function"
    ? tokens.widgetFillColor(settings)
    : bar ? bar.background : Commons.Color.background
  readonly property color chargingShimmerColor: v1CustomToneActive
    ? Qt.rgba(chargingDetailColor.r, chargingDetailColor.g,
        chargingDetailColor.b, chargingDetailColor.a * 0.18)
    : Qt.rgba(1, 1, 1, 0.18)
  readonly property bool iconOnly: tokens.v2Shell !== true
    && setting("displayMode", "full") === "icon-only"
  readonly property string displayMode: iconOnly ? "icon" : String(
    setting("displayMode", setting("compact", false) ? "icon" : "full"))
  readonly property string batteryOrientation:
    setting("batteryOrientation", "horizontal") === "vertical"
      ? "vertical" : "horizontal"
  readonly property bool compact: displayMode === "icon"
  readonly property bool compactValueVisible: !iconOnly && !!bar && !bar.vertical
    && (displayMode !== "icon" || tokens.v2Shell !== true)
  readonly property bool hasBattery: !!(powerService && powerService.hasBattery)
  readonly property int percent: powerService ? powerService.percent : 0
  readonly property bool charging: !!(powerService && powerService.charging)
  readonly property bool full: !!(powerService && powerService.fullyCharged)
  readonly property bool low: hasBattery && !charging && !full && percent <= 20
  readonly property string tooltipText: powerService
    ? powerService.batteryStatus + " · " + percent + "%"
      + (powerService.timeText ? " · " + powerService.timeText : "")
    : "Battery unavailable"
  property var detailOwner: null
  readonly property var interactionTarget: interaction
  readonly property var panelItem: panelLoader.item

  visible: hasBattery
  function lightY() { return height / 2 + (sign.m.paper ? 0 : sign.lightRow.dy + sign.m.plugGap / 2) }
  function lightTag() { return [low ? 0xF007B : 0xF0080, 'Battery', percent + '%',
    [powerService?.batteryStatus, powerService?.timeText].filter(Boolean).join(' · ')] }
  readonly property var sign: tokens.signFor?.(root) ?? null
  implicitWidth: visible ? surface.implicitWidth : 0
  implicitHeight: visible ? (sign ? sign.lightRow.height : bar ? bar.barSize : 28) : 0

  function syncDetailLease() {
    var wanted = opened && hasBattery ? powerService : null
    if (wanted === detailOwner) return
    if (detailOwner) detailOwner.releaseBatteryDetails()
    detailOwner = wanted && wanted.acquireBatteryDetails() !== false ? wanted : null
  }

  function syncPanelLoader() {
    if (!opened || !hasBattery) {
      panelLoader.source = ""
      return
    }
    panelLoader.setSource(panelSource, {
      anchorItem: surface,
      bar: Qt.binding(function() { return root.bar }),
      ownerWidget: root,
      powerService: Qt.binding(function() { return root.powerService })
    })
  }

  function activate() {
    if (!hasBattery) return false
    toggle()
    return true
  }

  function openSystemMonitor() {
    if (!bar || typeof bar.run !== "function") return false
    bar.run("omarchy-launch-or-focus-tui btop")
    return true
  }

  onOpenedChanged: {
    syncDetailLease()
    syncPanelLoader()
  }
  onHasBatteryChanged: {
    if (!hasBattery && opened) close()
    syncDetailLease()
  }
  onPowerServiceChanged: {
    syncDetailLease()
    if (!powerService && opened) close()
    if (opened && !panelLoader.item) syncPanelLoader()
  }
  Component.onDestruction: {
    if (detailOwner) detailOwner.releaseBatteryDetails()
    detailOwner = null
  }

  Item {
    id: surface
    anchors.centerIn: parent
    implicitWidth: !root.bar || !root.tokens ? 0
      : root.sign ? root.sign.hitWidth : content.implicitWidth + 2 * root.tokens.pillPaddingX
    implicitHeight: !root.bar || !root.tokens ? 0 : root.sign ? root.height : root.tokens.slotHeight
    width: implicitWidth
    height: implicitHeight

    Presentation.PillSurface {
      visible: !root.sign
      tokenSource: root.tokens
      settings: root.settings
      v1AppearanceEnabled: true
      anchors.fill: parent
      anchors.topMargin: root.tokens
        ? Math.round((parent.height - root.tokens.pillHeight) / 2) : 0
      anchors.bottomMargin: root.tokens
        ? Math.round((parent.height - root.tokens.pillHeight) / 2) : 0
      bar: root.bar
    }

    Loader {
      id: content
      z: root.sign ? 1 : 0
      anchors.centerIn: parent
      sourceComponent: !root.bar || !root.tokens ? null
        : root.sign?.m.paper ? paper : root.sign ? batterySign : root.displayMode === "text" ? textContent
        : root.displayMode === "icon" ? compactContent
        : root.tokens.v2Shell === true && root.displayMode === "full" ? compactContent : fullContent
    }

    Presentation.BarMouseArea {
      bar: root.bar
      id: interaction
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onEntered: if (root.bar) root.bar.showTooltip(surface, root.tooltipText)
      onExited: if (root.bar) root.bar.hideTooltip(surface)
      onActivated: {
        if (root.bar) root.bar.hideTooltip(surface)
        root.activate()
      }
    }
  }

  Loader { id: panelLoader }

  Component {
    id: paper
    Presentation.PaperSign {
      provider: root; number: root.percent; critical: root.low
      glyph: batteryIcon(root.percent, root.charging, root.full)
    }
  }
  Component {
    id: batterySign
    Presentation.LightMeter {
      id: charge
      sign: root.sign
      open: root.opened
      fraction: root.percent / 100
      pen: m.chargePen
      warning: root.low
      Presentation.LightStroke {
        cell: charge
        dy: charge.height / 2 - m.foot
        pen: m.chargePen
        track: true
        warning: root.low
        heat: warning ? 0 : charge.heat
        lit: root.powerService?.onMains ? 1 : 0
      }
    }
  }

  Component {
    id: fullContent
    Presentation.InkRow {
      optical: !root.bar || !root.bar.vertical
      spacing: root.tokens.contentGap
      Presentation.IconText {
        barText: true
        visible: root.displayMode === "full"
        anchors.verticalCenter: parent.verticalCenter
        text: "BAT"
        color: Qt.rgba(root.widgetInk.r, root.widgetInk.g,
          root.widgetInk.b, root.tokens.glassLabelAlpha || 0.68)
        font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
        font.pixelSize: root.tokens.labelSize
        font.letterSpacing: 0.5
        renderType: Text.NativeRendering
      }
      BatteryGauge {
        visible: root.displayMode !== "text"
        anchors.verticalCenter: parent.verticalCenter
        ratio: root.percent / 100
        charging: root.charging
        full: root.full
        low: root.low
        color: root.widgetInk
        detailColor: root.chargingDetailColor
        shimmerColor: root.chargingShimmerColor
        valueLabel: fullValue
      }
      Presentation.IconText {
        id: fullValue
        barText: true
        visible: root.displayMode !== "icon"
        anchors.verticalCenter: parent.verticalCenter
        text: root.percent + "%"
        color: root.widgetInk
        font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
        font.pixelSize: root.tokens.labelSize
        renderType: Text.NativeRendering
      }
    }
  }

  Component {
    id: compactContent
    Presentation.InkRow {
      optical: !root.bar || !root.bar.vertical
      inkGap: root.tokens.inkSpacing ? root.tokens.contentGap : -1
      spacing: root.tokens.compactGap
      BatteryGauge {
        visible: root.displayMode !== "text"
        anchors.verticalCenter: parent.verticalCenter
        ratio: root.percent / 100
        charging: root.charging
        full: root.full
        low: root.low
        color: root.widgetInk
        detailColor: root.chargingDetailColor
        shimmerColor: root.chargingShimmerColor
        valueLabel: compactValue
      }
      Presentation.IconText {
        id: compactValue
        barText: true
        anchors.verticalCenter: parent.verticalCenter
        visible: root.compactValueVisible
        text: root.percent + "%"
        color: root.widgetInk
        font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
        font.pixelSize: root.tokens.labelSize
        renderType: Text.NativeRendering
      }
    }
  }

  Component {
    id: textContent

    Presentation.IconText {
      barText: true
      text: root.percent + "%"
      color: root.widgetInk
      font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
      font.pixelSize: root.tokens.labelSize
      renderType: Text.NativeRendering
    }
  }

  component BatteryGauge: Item {
    id: gauge
    readonly property real inkLeft: batteryGlyph.inkLeft
    readonly property real inkRight: batteryGlyph.inkRight
    required property real ratio
    required property bool charging
    required property bool full
    required property bool low
    required property color color
    required property color detailColor
    required property color shimmerColor
    property Item valueLabel: null

    width: Commons.Style.space(19)
    height: Commons.Style.space(10)
    opacity: low ? pulse : 1
    property real pulse: 1

    Timer {
      interval: 100
      repeat: true
      running: gauge.visible && gauge.low
      property double startedAt: 0
      onRunningChanged: if (running) {
        startedAt = Date.now()
        gauge.pulse = 1
      }
      onTriggered: {
        // Sample the 2200 ms InOutSine cycle, without per-frame bar redraws.
        const elapsed = Math.round((Date.now() - startedAt) / interval) * interval
        gauge.pulse = 0.35 + 0.65 * (1 + Math.cos(2 * Math.PI * (elapsed % 2200) / 2200)) / 2
      }
    }

    readonly property bool horizontalCharging:
      root.batteryOrientation === "horizontal" && (charging || full)

    Presentation.BarGlyph {
      id: batteryGlyph
      anchors.fill: parent
      // Keep V1's approved paint; the V2 flat icon/value row uses the shared baseline rule.
      baselineTarget: root.tokens.v2Shell === true && root.batteryOrientation === "horizontal"
        && root.bar && !root.bar.vertical ? gauge.valueLabel : null
      nativeText: root.batteryOrientation === "vertical"
        ? verticalBatteryIcon(gauge.ratio * 100, gauge.charging, gauge.full)
        : batteryIcon(gauge.ratio * 100, gauge.charging, gauge.full)
      color: gauge.color
    }

    Text {
      id: chargingBolt
      visible: gauge.horizontalCharging
      // The FA outline body ends at 981 of 1038 font units; exclude its cap.
      x: batteryGlyph.symbolInk.x + batteryGlyph.symbolInk.width * 981 / 2076
        - boltInk.tightBoundingRect.x - boltInk.tightBoundingRect.width / 2
      y: batteryGlyph.baselineTarget && batteryGlyph.baselineTarget.visible
        ? boltPlacement.textTop(boltPlacement.snapY(batteryGlyph.symbolInk.y
            + batteryGlyph.symbolInk.height / 2 - (boltOutline.tightBoundingRect.y
              + boltOutline.tightBoundingRect.height / 2) / boltPlacement.metricScale), baselineOffset)
        : batteryGlyph.symbolInk.y + batteryGlyph.symbolInk.height / 2
          - baselineOffset - boltInk.tightBoundingRect.y
          - boltInk.tightBoundingRect.height / 2
      text: "\u{F140B}"
      textFormat: Text.PlainText
      font.family: Commons.Style.font.family
      // At iconFont 12, the upright bolt's ink matches this glyph at 9 px.
      font.pixelSize: Math.max(1, Math.round(Commons.Style.bar.iconFont * 9 / 12))
      color: root.chargingBoltColor
      style: Text.Outline
      styleColor: root.bar ? root.bar.background : Commons.Color.background
      renderType: Text.NativeRendering
    }

    Presentation.BarInk { id: boltPlacement; target: gauge }
    TextMetrics {
      id: boltOutline
      text: chargingBolt.text
      font: Qt.font({ family: chargingBolt.font.family,
        pixelSize: chargingBolt.font.pixelSize * boltPlacement.metricScale,
        hintingPreference: Font.PreferNoHinting })
    }
    TextMetrics {
      id: boltInk
      text: chargingBolt.text
      font: chargingBolt.font
    }
  }
}
