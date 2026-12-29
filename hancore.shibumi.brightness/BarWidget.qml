pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Commons as Commons
import qs.Ui as Ui
import "../hancore.shibumi.state/lib/presentation" as Presentation

Ui.Panel {
  id: root

  moduleName: "hancore.shibumi.brightness"
  manageIpc: false
  Presentation.HostTokens { id: hostTokens; bar: root.bar }
  property url popupSource: Qt.resolvedUrl("BrightnessPanel.qml")
  property var monitorServiceOverride: null

  readonly property var tokens: bar && "visualTokens" in bar
    && bar.visualTokens ? bar.signPalette ?? bar.visualTokens : hostTokens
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
  readonly property bool compactValueVisible: !iconOnly && !!bar && !bar.vertical
    && (displayMode !== "icon" || tokens.v2Shell !== true)
  readonly property var monitorService: monitorServiceOverride
    || (bar && bar.shell && typeof bar.shell.serviceFor === "function"
      ? bar.shell.serviceFor("hancore.shibumi.brightness") : null)
  property var visualBarLease: null
  property var visualBarLeaseService: null
  property real wheelAccumulator: 0
  readonly property bool monitorReady: monitorService && monitorService.ready
  readonly property bool brightnessAvailable: monitorReady
    && monitorService.brightnessAvailable
  readonly property bool internalDisplay: monitorReady
    && hasInternalDisplay(monitorService.displays)
  readonly property int percent: monitorReady
    ? monitorService.brightnessPercent : 0
  readonly property int displayCount: monitorReady
    && Array.isArray(monitorService.displays) ? monitorService.displays.length : 0
  readonly property string displayGlyph: Quickshell.screens.length > 1
    ? "󰍺" : "󰍹"
  readonly property string displayLabel: {
    const window = root.QsWindow ? root.QsWindow.window : null
    const name = window && window.screen
      ? String(window.screen.name || "").trim() : ""
    return name || "DISP"
  }
  readonly property string tooltipText: !monitorReady ? "Display unavailable"
    : brightnessAvailable ? "Brightness · " + percent + "%"
    : "Display controls"
  readonly property var panelItem: popupLoader.item
  readonly property bool panelLoaded: panelItem !== null
  readonly property var interactionTarget: actionButton

  function lightTag() { return [0xF00E0, ...tooltipText.split(' · ')] }
  readonly property var sign: tokens.signFor?.(root) ?? null
  visible: sign ? brightnessAvailable : monitorReady
  implicitWidth: visible ? surface.implicitWidth : 0
  implicitHeight: visible ? (sign ? sign.lightRow.height : bar ? bar.barSize : 28) : 0

  function setting(name, fallback) {
    const value = settings ? settings[name] : undefined
    return value === undefined || value === null ? fallback : value
  }

  function hasInternalDisplay(displays) {
    const rows = Array.isArray(displays) ? displays : []
    for (let i = 0; i < rows.length; i++) {
      if (/^(eDP|LVDS|DSI)-/.test(String(rows[i] && rows[i].name || "")))
        return true
    }
    return false
  }

  function childPanelWidget(pluginId) {
    const id = String(pluginId || "")
    return id === moduleName || id === "omarchy.monitor" ? root : null
  }

  function ownsPanelWidget(owner) { return owner === root }

  function adjustBrightness(delta) {
    return monitorService && monitorService.setBrightness(percent + Number(delta || 0))
  }

  function adjustBrightnessFromWheel(delta) {
    if (!brightnessAvailable) return false
    const wheel = Commons.Util.wheelSteps(wheelAccumulator, Number(delta || 0))
    wheelAccumulator = wheel.remainder
    if (wheel.steps === 0) return false
    if (!adjustBrightness(wheel.steps * 5)) return false
    if (typeof monitorService.showBrightnessOsd === "function")
      monitorService.showBrightnessOsd(monitorService.brightnessPercent)
    return true
  }

  function syncVisualBarLease() {
    if (visualBarLeaseService && visualBarLease
        && typeof visualBarLeaseService.releaseVisualBar === "function")
      visualBarLeaseService.releaseVisualBar(visualBarLease)
    visualBarLease = null
    visualBarLeaseService = null
    if (!Qt.isQtObject(bar) || !monitorService
        || typeof monitorService.acquireVisualBar !== "function") return
    const lease = monitorService.acquireVisualBar(root, bar)
    if (!lease) return
    visualBarLeaseService = monitorService
    visualBarLease = lease
  }

  function syncPanelLoader() {
    popupLoader.source = ""
    if (!opened || !monitorReady || !String(popupSource)) return
    monitorService.refresh()
    popupLoader.setSource(popupSource, {
      anchorItem: surface,
      bar: root.bar,
      ownerWidget: root,
      monitorService: monitorService
    })
  }

  onOpenedChanged: syncPanelLoader()
  onMonitorReadyChanged: syncPanelLoader()
  onPopupSourceChanged: syncPanelLoader()
  onMonitorServiceChanged: syncVisualBarLease()
  onBarChanged: syncVisualBarLease()
  Component.onCompleted: syncVisualBarLease()
  Component.onDestruction: {
    close()
    if (visualBarLeaseService && visualBarLease
        && typeof visualBarLeaseService.releaseVisualBar === "function")
      visualBarLeaseService.releaseVisualBar(visualBarLease)
    visualBarLease = null
    visualBarLeaseService = null
  }

  Loader { id: popupLoader }

  Item {
    id: surface
    anchors.centerIn: parent
    implicitWidth: !root.bar || !root.tokens ? 0
      : root.sign ? root.sign.hitWidth : content.implicitWidth + 2 * root.tokens.pillPaddingX
    implicitHeight: !root.bar || !root.tokens ? 0 : root.sign ? root.height : root.tokens.slotHeight
    width: implicitWidth
    height: implicitHeight

    Loader {
      anchors.fill: parent
      anchors.topMargin: root.tokens
        ? Math.round((parent.height - root.tokens.pillHeight) / 2) : 0
      anchors.bottomMargin: root.tokens
        ? Math.round((parent.height - root.tokens.pillHeight) / 2) : 0
      active: !root.sign && root.bar !== null && root.tokens !== null
      sourceComponent: Component {
        Presentation.PillSurface {
          tokenSource: root.tokens
          anchors.fill: parent
          bar: root.bar
          settings: root.settings
          v1AppearanceEnabled: true
        }
      }
    }

    Loader {
      id: content
      z: root.sign ? 1 : 0
      anchors.centerIn: parent
      sourceComponent: !root.bar || !root.tokens ? null
        : root.sign?.m.paper ? paper : root.sign ? meter : root.internalDisplay
        ? (root.displayMode === "icon"
          ? compactBrightnessContent
          : root.tokens.v2Shell === true && root.displayMode === "full"
            ? compactBrightnessContent
          : root.displayMode === "text"
            ? textBrightnessContent : fullBrightnessContent)
        : horizontalDisplayContent
    }

    Ui.WidgetButton {
      id: actionButton
      anchors.fill: parent
      bar: root.monitorReady ? root.bar : null
      text: " "
      keepSpace: true
      horizontalMargin: 0
      verticalPadding: 0
      fixedWidth: surface.width
      fixedHeight: surface.height
      tooltipText: root.tooltipText
      onPressed: function(_button) { root.toggle() }
      onWheelMoved: function(delta) { root.adjustBrightnessFromWheel(delta) }
    }
  }

  Component {
    id: fullBrightnessContent

    Row {
      spacing: root.tokens.contentGap

      Presentation.IconText {
        barText: true
        visible: root.displayMode === "full"
        anchors.verticalCenter: parent.verticalCenter
        text: "BRI"
        color: Qt.rgba(root.widgetInk.r, root.widgetInk.g,
          root.widgetInk.b, root.tokens.glassLabelAlpha || 0.68)
        font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
        font.pixelSize: root.tokens.labelSize
        font.letterSpacing: 0.5
        renderType: Text.NativeRendering
      }

      SunIndicator {
        visible: root.displayMode !== "text"
        anchors.verticalCenter: parent.verticalCenter
        ratio: root.percent / 100
        color: root.widgetInk
      }

      Presentation.IconText {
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
    id: compactBrightnessContent

    Presentation.InkRow {
      inkGap: root.tokens.inkSpacing ? root.tokens.contentGap : -1
      optical: false
      spacing: root.tokens.compactGap

      SunIndicator {
        visible: root.displayMode !== "text"
        anchors.verticalCenter: parent.verticalCenter
        ratio: root.percent / 100
        color: root.widgetInk
      }

      Presentation.IconText {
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
    id: textBrightnessContent

    Presentation.IconText {
      barText: true
      text: root.percent + "%"
      color: root.widgetInk
      font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
      font.pixelSize: root.tokens.labelSize
      renderType: Text.NativeRendering
    }
  }

  Component {
    id: horizontalDisplayContent

    Presentation.InkRow {
      digitSlots: false
      inkGap: root.tokens.inkSpacing ? root.tokens.contentGap : -1
      optical: false
      spacing: root.tokens.v2Shell === true
        ? root.tokens.compactGap : root.tokens.contentGap

      Presentation.BarGlyph {
        visible: root.displayMode !== "text"
        anchors.verticalCenter: parent.verticalCenter
        text: root.displayGlyph
        color: root.widgetInk
        font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
        font.pixelSize: root.tokens.iconSize
        // Keep the old advance/line box; resize and center only the painted ink.
        symbol: false
        nativeLineBox: false
        paintPixelSize: Math.max(1, Commons.Style.bar.iconFont
          - (root.displayGlyph === "󰍺" ? 2 : 1))
        renderType: Text.NativeRendering
      }

      Presentation.IconText {
        barText: true
        visible: root.displayMode !== "icon"
        anchors.verticalCenter: parent.verticalCenter
        text: root.displayLabel
        color: root.tokens.v2Shell === true ? root.widgetInk
          : Qt.rgba(root.widgetInk.r, root.widgetInk.g, root.widgetInk.b, root.tokens.glassLabelAlpha || 0.68)
        font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
        font.pixelSize: root.tokens.labelSize
        font.letterSpacing: root.tokens.v2Shell === true ? 0 : 0.5
        renderType: Text.NativeRendering
      }
    }
  }

  Component {
    id: paper
    Presentation.PaperSign {
      provider: root; optical: .86
      glyph: String.fromCodePoint(root.percent > 66 ? 0xF00E0 : root.percent > 33 ? 0xF00DF : 0xF00DE)
    }
  }
  Component {
    id: meter
    Presentation.LightMeter {
      sign: root.sign
      open: root.opened
      fraction: root.percent / 100
    }
  }

  component SunIndicator: Item {
    id: sun

    required property real ratio
    required property color color

    width: Commons.Style.space(13)
    height: Commons.Style.space(13)

    readonly property real inkLeft: sunGlyph.inkLeft
    readonly property real inkRight: sunGlyph.inkRight
    Presentation.BarGlyph {
      id: sunGlyph
      anchors.fill: parent
      text: "󰖙"
      font.family: Commons.Style.font.family
      color: sun.color
      Behavior on color { enabled: root.bar?.foregroundAnimationEnabled !== false; ColorAnimation { duration: 200 } }
    }
  }
}
