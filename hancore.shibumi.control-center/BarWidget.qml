pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Ui as Ui
import qs.Commons as Commons
import "HostIdentity.js" as HostIdentity
import "../hancore.shibumi.state/runtime" as SuiteRuntime
import "../hancore.shibumi.state/lib/presentation" as Presentation

Ui.Panel {
  id: root

  moduleName: "hancore.shibumi.control-center"
  manageIpc: false
  Presentation.HostTokens { id: hostTokens; bar: root.bar; serviceShell: suiteShell }

  SuiteRuntime.HostShell { id: suiteShell; host: root.bar ? root.bar.shell : null }
  readonly property var hostShell: suiteShell
  readonly property var nativeSections: SuiteRuntime.HostContract.nativeSections
  readonly property string trayDrawerDiagnostic: SuiteRuntime.HostContract.trayDrawerDiagnostic
  function nativeDefaultSection(value) {
    return SuiteRuntime.HostContract.nativeDefaultSection(value,
      "barSections" in Commons.Util ? Commons.Util.barSections : undefined)
  }
  readonly property var tokens: bar && "visualTokens" in bar
    && bar.visualTokens ? bar.visualTokens : hostTokens
  readonly property color widgetInk: tokens
    && typeof tokens.widgetContentColor === "function"
    ? tokens.widgetContentColor(settings, bar ? bar.urgent : "white")
    : (bar ? bar.urgent : "white")
  readonly property string shellStyle: tokens
    && tokens.shellStyle !== undefined ? String(tokens.shellStyle) : "shibumi"
  readonly property bool customDecorated: !!(tokens
    && ((typeof tokens.widgetHasFill === "function"
          && tokens.widgetHasFill(settings))
      || (typeof tokens.widgetHasBorder === "function"
          && tokens.widgetHasBorder(settings))))
  readonly property bool surfaceDisabled: !!(tokens
    && typeof tokens.widgetColorMode === "function"
    && tokens.widgetColorMode(settings) === "none")
  readonly property bool stockOmarchyHost:
    HostIdentity.isStockOmarchyHost(bar)
  readonly property bool nativePillSurfaceVisible: !stockOmarchyHost
    && !!tokens && shellStyle === "shibumi"
  readonly property bool v1CustomFill: nativePillSurfaceVisible && !!(tokens
    && typeof tokens.widgetHasFill === "function"
    && tokens.widgetHasFill(settings))
  readonly property color v1FillColor: v1CustomFill
    && typeof tokens.widgetFillColor === "function"
    ? tokens.widgetFillColor(settings) : "transparent"
  readonly property real v1FillOpacity: v1CustomFill
    && typeof tokens.widgetSurfaceOpacity === "function"
    ? tokens.widgetSurfaceOpacity(settings) : 1
  readonly property color renderedPillFillColor: v1CustomFill
    ? Qt.rgba(v1FillColor.r, v1FillColor.g, v1FillColor.b,
        v1FillColor.a * v1FillOpacity)
    : tokens && tokens.pill !== undefined ? tokens.pill : "transparent"
  readonly property var stateService: hostShell
    && typeof hostShell.serviceFor === "function"
    ? hostShell.serviceFor("hancore.shibumi.state") : null
  readonly property int barSize: bar ? Number(bar.barSize || 0) : 0
  readonly property bool panelLoaded: panelLoader.item !== null
  readonly property var panelItem: panelLoader.item
  readonly property bool v1TintedLauncherIconVisible: iconMode
    && !stockOmarchyHost && launcherConfig.icon === "shibumi" && v1CustomFill
  function sideEmblem(paper) {
    return launcherConfig.v3Icon || (!paper ? "shibumi"
      : launcherConfig.mode === "icon" ? launcherConfig.icon : "dragon")
  }
  function lightTag() { return [0xF0F64, 'Shibumi settings'] }
  readonly property var light: tokens.lightFor?.(root) ?? null
  readonly property bool animationActive: pointer.containsMouse && !light
  readonly property var launcherStateConfig: stateService
    && stateService.requestedConfig ? stateService.requestedConfig
    : stateService && stateService.config ? stateService.config : ({})
  readonly property var launcherConfig: launcherStateConfig.launcher
    || ({ mode: "text", text: "shibumi", icon: "omarchy" })
  readonly property bool iconOnly: shellStyle === "shibumi"
    && setting("displayMode", "full") === "icon-only"
  readonly property bool iconMode: stockOmarchyHost || iconOnly
    || String(launcherConfig.mode || "text") === "icon"
  readonly property string effectiveLauncherText:
    String(launcherConfig.text || "shibumi")
  readonly property bool shibumiWordmark: !iconMode
    && effectiveLauncherText === "shibumi"
  readonly property bool archWordmark: !iconMode && effectiveLauncherText === "arch"
  readonly property bool hyprlandWordmark: !iconMode
    && effectiveLauncherText === "hyprland"
  readonly property bool omacomWordmark: !iconMode
    && effectiveLauncherText === "omacom"
  readonly property url wordmarkSource: omacomWordmark
    ? Qt.resolvedUrl("assets/omacom-text.png")
    : hyprlandWordmark
      ? Qt.resolvedUrl("assets/bob3.png")
      : Qt.resolvedUrl("assets/bob2.png")
  readonly property real wordmarkAspect: omacomWordmark ? 550 / 112
    : archWordmark ? 86 / 17 : hyprlandWordmark ? 948 / 154 : 656 / 192
  readonly property real logoHeight: iconMode ? 18
    : shibumiWordmark ? 14 : hyprlandWordmark ? 16
      : omacomWordmark ? 14 : archWordmark ? 17 : 20
  readonly property real logoPadding: tokens && tokens.inkSpacing ? 2 * tokens.pillPaddingX
    : iconMode ? 8
    : shibumiWordmark ? 12 : hyprlandWordmark ? 10
      : omacomWordmark ? 12 : archWordmark ? 8 : 12
  readonly property real archWordHeight: 13
  readonly property real archWordLogoWidth: 15
  readonly property real archWordLeftPad: 1
  readonly property real archWordRightPad: 3
  readonly property real archWordGap: 3
  readonly property real archWordJoinGap: 3
  readonly property real archWordArchWidth: Math.round(archWordHeight * 605 / 231)
  readonly property real archWordLinuxWidth: Math.round(archWordHeight * 549 / 230)
  readonly property real archWordmarkWidth: archWordLeftPad + archWordRightPad
    + archWordLogoWidth + archWordGap + archWordArchWidth + archWordJoinGap
    + archWordLinuxWidth
  TextMetrics {
    id: launcherMetrics
    text: launcherGlyph.text
    font.family: launcherGlyph.font.family
    font.pixelSize: launcherGlyph.font.pixelSize * 64
  }
  readonly property bool inkSpacing: !!tokens?.inkSpacing
  // Keep the artwork at its original size. Only the horizontal V2 slot
  // excludes the outside bearings (including the SVG and PNG margins).
  readonly property real iconWidth: !inkSpacing ? 16
    : launcherConfig.icon === "shibumi" ? 18 * 20 / 24 : launcherMetrics.tightBoundingRect.width / 64
  readonly property real wordWidth: shibumiWordmark ? (inkSpacing ? word.implicitWidth : Math.ceil(shibumiMetrics.advanceWidth))
    : archWordmark ? archWordmarkWidth : Math.round(logoHeight * wordmarkAspect)
  readonly property real wordLeft: !inkSpacing ? 0
    : shibumiWordmark ? shibumiMetrics.tightBoundingRect.x / 64
    : archWordmark ? archWordLeftPad + (archWordLogoWidth - archLogo.advance.width) / 2 : 0
  readonly property real logoWidth: iconMode ? iconWidth : !inkSpacing ? wordWidth
    : shibumiWordmark ? shibumiMetrics.tightBoundingRect.width / 64
    : archWordmark ? wordWidth - wordLeft - archWordRightPad
    : hyprlandWordmark || omacomWordmark ? wordWidth : wordWidth * 649 / 656
  property url panelSource: Qt.resolvedUrl("ControlCenterPanel.qml")
  property var pluginUpdateServiceOverride: null
  readonly property var activePluginUpdateService:
    pluginUpdateServiceOverride || (hostShell
      && typeof hostShell.serviceFor === "function"
      ? hostShell.serviceFor("hancore.shibumi.control-center") : null)
  property real phase: 0
  property var registeredBar: null
  property string pendingPage: ""
  property url loadedPanelSource: ""

  HealthService { id: healthState }
  SwitchService { id: switchState }

  implicitWidth: light ? barSize : logoWidth + logoPadding
  implicitHeight: light ? 2 * light.startAbove : barSize

  TextMetrics {
    id: shibumiMetrics
    text: "SHIBUMI"
    font.family: root.bar ? root.bar.fontFamily : "monospace"
    font.pixelSize: root.inkSpacing ? 11 * 64 : 11
    font.weight: Font.Medium
    font.letterSpacing: root.inkSpacing ? 1.2 * 64 : 1.2
  }

  function injectPanel(item) {
    if (!item) return
    if ("anchorItem" in item) item.anchorItem = pill
    if ("bar" in item) item.bar = Qt.binding(function() { return root.bar })
    if ("ownerWidget" in item) item.ownerWidget = root
    if ("stateService" in item)
      item.stateService = Qt.binding(function() { return root.stateService })
    if ("healthService" in item) item.healthService = healthState
    if ("switchService" in item) item.switchService = switchState
    if ("pluginUpdateService" in item)
      item.pluginUpdateService = Qt.binding(function() { return root.activePluginUpdateService })
  }

  function syncPanelLoader() {
    const source = String(panelSource || "")
    if ((!opened && !(panelItem && panelItem.pluginOperationRunning))
        || !stateService || !stateService.ready || source === "") {
      loadedPanelSource = ""
      panelLoader.source = ""
      return
    }
    if (String(loadedPanelSource) === source
        && (panelLoader.item || panelLoader.status === Loader.Loading)) {
      injectPanel(panelLoader.item)
      return
    }
    loadedPanelSource = panelSource
    panelLoader.setSource(panelSource, {
      anchorItem: pill,
      bar: Qt.binding(function() { return root.bar }),
      ownerWidget: root,
      stateService: Qt.binding(function() { return root.stateService }),
      healthService: healthState,
      switchService: switchState,
      pluginUpdateService: Qt.binding(function() { return root.activePluginUpdateService })
    })
  }

  onOpenedChanged: {
    syncPanelLoader()
  }
  Connections {
    target: root.panelItem
    function onPluginOperationRunningChanged() {
      // Let the Process exit callback finish before releasing its panel.
      if (!root.opened) Qt.callLater(root.syncPanelLoader)
    }
  }
  onStateServiceChanged: syncPanelLoader()
  Connections {
    target: root.stateService
    function onReadyChanged() { root.syncPanelLoader() }
  }
  onPanelSourceChanged: syncPanelLoader()
  onPanelLoadedChanged: {
    if (!panelLoaded || pendingPage === "") return
    const requested = pendingPage
    pendingPage = ""
    if (panelItem && typeof panelItem.showSettingsPage === "function")
      panelItem.showSettingsPage(requested)
  }

  function openPage(page) {
    const requested = String(page || "")
    if (requested === "") return false
    pendingPage = requested
    open()
    if (panelLoaded) {
      pendingPage = ""
      return panelItem.showSettingsPage(requested)
    }
    return true
  }

  function close() {
    if (bar && typeof bar.cancelWidgetRestore === "function") {
      const window = root.QsWindow ? root.QsWindow.window : null
      const outputName = window && window.screen
        ? String(window.screen.name || "") : ""
      bar.cancelWidgetRestore(moduleName, root, outputName)
    }
    controller.hide()
  }

  function triggerPress(mouseButton) {
    if (mouseButton !== Qt.LeftButton) return false
    if (bar) bar.hideTooltip(root)
    root.toggle()
    return true
  }

  function syncClickRegistration() {
    if (registeredBar && typeof registeredBar.unregisterClickTarget === "function")
      registeredBar.unregisterClickTarget(root)
    registeredBar = bar
    if (registeredBar && typeof registeredBar.registerClickTarget === "function")
      registeredBar.registerClickTarget(root)
  }

  function iconGlyph(id) {
    if (id === "omarchy") return String.fromCodePoint(0xE900)
    if (id === "hyprland") return ""
    if (id === "arch") return ""
    if (id === "grid") return ""
    if (id === "spark") return ""
    if (id === "power") return ""
    if (id === "dragon") return "⻯"
    if (id === "mark") return ""
    if (id === "nix") return ""
    if (id === "branch") return ""
    if (id === "rebel") return ""
    return String.fromCodePoint(0xE900)
  }

  function iconFont(id) { return id === "omarchy" ? "omarchy" : bar.fontFamily }
  function iconSize(id) {
    if (id === "omarchy") return 15
    if (id === "arch") return 17
    if (id === "dragon") return 16
    return 16
  }
  function iconXOffset(id) {
    if (id === "omarchy" || id === "mark") return 0.5
    if (id === "arch") return 1
    if (id === "grid") return -1
    return 0
  }
  function iconYOffset(id) {
    return id === "mark" ? 0.5 : 0
  }

  onBarChanged: {
    syncClickRegistration()
    syncPanelLoader()
  }
  Component.onCompleted: syncClickRegistration()
  Component.onDestruction: {
    if (registeredBar && typeof registeredBar.unregisterClickTarget === "function")
      registeredBar.unregisterClickTarget(root)
  }

  Timer {
    interval: 100
    repeat: true
    running: root.animationActive
    property double startedAt: 0
    onRunningChanged: if (running) {
      startedAt = Date.now()
      root.phase = 0
    }
    onTriggered: {
      // Retain the linear 2600 ms wave cycle at a low paint cadence.
      const elapsed = Math.round((Date.now() - startedAt) / interval) * interval
      root.phase = 2 * Math.PI * (elapsed % 2600) / 2600
    }
  }

  Loader {
    id: pillShadow
    anchors.fill: pill
    active: !root.light && root.nativePillSurfaceVisible
      && root.tokens.shadowEnabled === true && !root.tokens.glass
    z: -1
    sourceComponent: RectangularShadow {
      radius: pill.radius
      blur: 8
      offset: Qt.vector2d(0, root.bar?.position === "bottom" ? -1 : 1)
      color: root.tokens?.pillShadow ?? "transparent"
    }
  }

  Rectangle {
    id: pill
    visible: !root.light
    anchors.centerIn: parent
    width: root.logoWidth + root.logoPadding
    height: root.tokens ? root.tokens.pillHeight : 24
    radius: root.tokens ? root.tokens.pillRadius : 12
    color: !root.nativePillSurfaceVisible ? "transparent"
      : pillShadow.active && root.tokens.paper !== undefined
      ? Qt.tint(root.tokens.paper, root.renderedPillFillColor) : root.renderedPillFillColor
    border.color: root.nativePillSurfaceVisible
      ? root.tokens.pillBorder : "transparent"
    border.width: root.nativePillSurfaceVisible
      ? root.tokens.pillBorderWidth : 0
    clip: true

    Canvas {
      id: wave
      anchors.fill: parent
      opacity: root.animationActive ? 0.55 : 0
      visible: opacity > 0.001

      Behavior on opacity {
        NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
      }

      onPaint: {
        const context = getContext("2d")
        context.clearRect(0, 0, width, height)
        const centerY = height / 2
        const amplitude = 3
        const frequency = 4 * Math.PI / width

        function drawWave(offset, alpha) {
          context.beginPath()
          for (let x = 0; x <= width; x += 2) {
            const y = centerY + Math.sin(x * frequency + root.phase + offset)
              * amplitude
            if (x === 0) context.moveTo(x, y)
            else context.lineTo(x, y)
          }
          context.strokeStyle = Qt.rgba(root.widgetInk.r, root.widgetInk.g,
            root.widgetInk.b, alpha)
          context.lineWidth = 1.5
          context.lineCap = "round"
          context.stroke()
        }

        drawWave(0, 0.45)
        drawWave(Math.PI, 0.22)
      }

      Connections {
        target: root
        function onPhaseChanged() { wave.requestPaint() }
      }
      Connections {
        target: root.bar
        function onUrgentChanged() { wave.requestPaint() }
      }
      Component.onCompleted: requestPaint()
    }
  }

  Item {
    visible: !root.light && !root.iconMode
    anchors.verticalCenter: parent.verticalCenter
    anchors.left: parent.left
    anchors.leftMargin: root.inkSpacing ? root.logoPadding / 2 - root.wordLeft
      : Math.round(parent.width / 2) - Math.round(width / 2)
    width: root.wordWidth
    height: root.logoHeight

    Item {
      visible: root.archWordmark
      anchors.fill: parent

      Text {
        id: archLogo
        anchors.left: parent.left
        anchors.leftMargin: root.archWordLeftPad
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 0.5
        width: root.archWordLogoWidth
        horizontalAlignment: Text.AlignHCenter
        text: ""
        color: root.widgetInk
        renderType: Text.QtRendering
        font.family: root.bar ? root.bar.fontFamily : "sans-serif"
        font.pixelSize: 15
      }

      FlatTintedImage {
        anchors.left: archLogo.right
        anchors.leftMargin: root.archWordGap
        anchors.verticalCenter: parent.verticalCenter
        width: root.archWordArchWidth
        height: root.archWordHeight
        source: Qt.resolvedUrl("assets/arch-header-arch.png")
        tint: root.widgetInk
      }

      FlatTintedImage {
        anchors.right: parent.right
        anchors.rightMargin: root.archWordRightPad
        anchors.verticalCenter: parent.verticalCenter
        width: root.archWordLinuxWidth
        height: root.archWordHeight
        source: Qt.resolvedUrl("assets/arch-header-linux.png")
        tint: root.widgetInk
      }
    }

    Presentation.IconText {
      barText: true
      id: word
      visible: root.shibumiWordmark
      anchors.centerIn: parent
      text: "SHIBUMI"
      color: root.widgetInk
      renderType: Text.NativeRendering
      font.family: root.bar ? root.bar.fontFamily : "monospace"
      font.pixelSize: 11
      font.weight: Font.Medium
      font.letterSpacing: 1.2
    }

    FlatTintedImage {
      visible: !root.archWordmark && !root.shibumiWordmark
      anchors.fill: parent
      source: root.wordmarkSource
      tint: root.widgetInk
    }
  }

  Item {
    visible: !root.light && root.iconMode
    anchors.verticalCenter: parent.verticalCenter
    anchors.left: parent.left
    anchors.leftMargin: (root.inkSpacing ? parent.width / 2 : Math.round(parent.width / 2)) - width / 2
    width: root.stockOmarchyHost ? 18 : 16
    height: root.tokens ? root.tokens.pillHeight : 24

    Text {
      id: launcherGlyph
      visible: !root.stockOmarchyHost
        && root.launcherConfig.icon !== "shibumi"
      anchors.centerIn: parent
      anchors.horizontalCenterOffset: root.inkSpacing
        ? Math.round(width / 2) - root.iconWidth / 2 - launcherMetrics.tightBoundingRect.x / 64
        : root.iconXOffset(root.launcherConfig.icon)
      anchors.verticalCenterOffset: root.iconYOffset(root.launcherConfig.icon)
      text: root.iconGlyph(root.launcherConfig.icon)
      color: root.widgetInk
      renderType: Text.QtRendering
      font.family: root.iconFont(root.launcherConfig.icon)
      font.pixelSize: root.iconSize(root.launcherConfig.icon)
    }

    Image {
      visible: root.stockOmarchyHost
        || (root.launcherConfig.icon === "shibumi" && !root.v1CustomFill)
      anchors.centerIn: parent
      width: 18
      height: 18
      source: Qt.resolvedUrl("assets/shibumi-icon-hikiryo.svg")
      fillMode: Image.PreserveAspectFit
      sourceSize.width: 24
      sourceSize.height: 24
      smooth: true
      mipmap: true
    }

    FlatTintedImage {
      id: v1TintedLauncherIcon
      visible: !root.stockOmarchyHost
        && root.launcherConfig.icon === "shibumi"
        && root.v1CustomFill
      anchors.centerIn: parent
      width: 18
      height: 18
      source: Qt.resolvedUrl("assets/shibumi-icon-hikiryo.svg")
      tint: root.widgetInk
    }
  }

  Loader {
    id: panelLoader

    onLoaded: root.injectPanel(item)
  }

  Loader {
    anchors.fill: parent
    active: !!root.light
    z: 1
    sourceComponent: Presentation.LightCell {
      id: start
      m: root.light
      open: root.opened
      readonly property string emblem: root.sideEmblem(m.paper)
      readonly property color ink: m.paper ? (root.tokens.dark ? root.tokens.paper : root.tokens.plate) : root.tokens.accent
      Rectangle {
        visible: start.m.paper; anchors.centerIn: parent; anchors.verticalCenterOffset: -1
        width: 25 * start.m.zoom; height: width; radius: 3; color: root.tokens.accent
      }
      Presentation.LightText {
        printed: start.m.paper
        visible: start.emblem !== 'shibumi'
        text: start.emblem === 'dragon' ? '竜' : root.iconGlyph(start.emblem)
        font.family: start.emblem !== 'dragon' ? root.iconFont(start.emblem)
          : start.m.paper ? 'Noto Serif CJK JP' : 'Noto Sans CJK JP'
        font.weight: start.m.paper && start.emblem === 'dragon' ? Font.Bold : Font.Medium
        pixels: start.m.startSize * (start.m.paper ? start.m.zoom : 1)
        centerY: start.m.startAbove - (start.m.paper ? 1 : 0)
        limit: start.m.logo
        color: start.ink
      }
      Presentation.LightStroke {
        readonly property string mode: m.arcs.menu?.light ?? 'dim'
        visible: !m.paper && mode !== 'off'
        cell: start; radius: 13; pen: 2; core: palette.hot
        track: mode === 'dim'; lit: track ? .5 + .5 * heat : 1
        glow: track ? 'transparent' : palette.glow
        body: track ? 'transparent' : palette.body
      }
      Loader {
        anchors.fill: parent
        active: !start.m.paper && start.emblem === 'shibumi'
        sourceComponent: Item {
          Presentation.LightStroke { cell: start; dy: -4.2; pen: 1.7; line: Qt.vector4d(-4.6, 0, 4.6, 0) }
          Presentation.LightStroke { cell: start; pen: 1.7; line: Qt.vector4d(-5.6, 0, 5.6, 0) }
          Presentation.LightStroke { cell: start; dy: 4.2; pen: 1.7; line: Qt.vector4d(-3.4, 0, 3.4, 0) }
        }
      }
      FlatTintedImage {
        visible: start.m.paper && start.emblem === 'shibumi'
        anchors.centerIn: parent
        width: 17; height: width
        anchors.verticalCenterOffset: -1
        source: v1TintedLauncherIcon.source
        tint: start.ink
      }
    }
  }

  MouseArea {
    id: pointer
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton
    cursorShape: Qt.PointingHandCursor
    onEntered: if (root.bar) root.bar.showTooltip(root, "Shibumi settings")
    onExited: if (root.bar) root.bar.hideTooltip(root)
    onClicked: function(mouse) { root.triggerPress(mouse.button) }
  }
}
