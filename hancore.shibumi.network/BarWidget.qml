pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons as Commons
import qs.Ui as Ui
import "../hancore.shibumi.state/lib/presentation" as Presentation

Ui.Panel {
  id: root

  moduleName: "hancore.shibumi.network"
  manageIpc: false
  Presentation.HostTokens { id: hostTokens; bar: root.bar }
  property url popupSource: Qt.resolvedUrl("NetworkPanel.qml")
  property var networkServiceOverride: null
  property var sessionService: null
  property var trafficService: null
  property string pendingPresentationMode: ""
  property int presentationAttempts: 0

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
  readonly property var networkService: networkServiceOverride
    || (bar && bar.shell && typeof bar.shell.serviceFor === "function"
      ? bar.shell.serviceFor("hancore.shibumi.network") : null)
  function networkValue(fallback, reader) {
    const service = networkService
    return service && service.ready ? reader(service) : fallback
  }
  readonly property bool networkReady: networkService && networkService.ready
  readonly property bool backendAvailable: networkValue(false, service => service.backendAvailable)
  readonly property string mode: networkValue("none", service => service.kind === "wifi" ? "wifi" : service.kind === "ethernet" ? "ethernet" : "none")
  readonly property string label: networkValue("", service => service.label)
  readonly property string displayLabel: mode === "none"
    ? "Offline" : mode === "ethernet" ? "Ethernet" : (label || "Wi-Fi")
  readonly property int signal: networkValue(0, service => service.signalStrength)
  readonly property real downloadRate: networkValue(0, service => Math.max(0, Number(service.downloadRate || 0)))
  readonly property real uploadRate: networkValue(0, service => Math.max(0, Number(service.uploadRate || 0)))
  readonly property bool v2Presentation: tokens && tokens.v2Shell === true
  readonly property string v2MonoFont: "JetBrainsMono Nerd Font"
  readonly property bool trafficPresentationVisible: visible && !!bar && !!tokens
    && !bar.vertical && displayMode !== "icon" && displayMode !== "text"
  property var downloadHistory: []
  property var uploadHistory: []
  readonly property int trafficHistoryLimit: 30
  readonly property string wifiIcon: signal <= 0 ? "signal_wifi_off"
    : signal < 22 ? "network_wifi_1_bar"
    : signal < 44 ? "network_wifi_2_bar"
    : signal < 66 ? "network_wifi_3_bar" : "signal_wifi_4_bar"
  readonly property string stateIcon: mode === "wifi" ? wifiIcon
    : mode === "ethernet" ? "lan" : "signal_wifi_off"
  readonly property string stateGlyph: stateIcon === "lan" ? "\uEB2F"
    : stateIcon === "network_wifi_1_bar" ? "\uEBE4"
    : stateIcon === "network_wifi_2_bar" ? "\uEBD6"
    : stateIcon === "network_wifi_3_bar" ? "\uEBE1"
    : stateIcon === "signal_wifi_4_bar" ? "\uF065" : "\uE1DA"
  readonly property string tooltipText: !networkReady ? "Network unavailable"
    : mode === "wifi" ? (label || "Wi-Fi") + " · " + signal + "%"
    : mode === "ethernet" ? "Ethernet · " + (label || "connected")
    : backendAvailable ? "Offline" : "NetworkManager unavailable"
  readonly property var panelItem: popupLoader.item
  readonly property bool panelLoaded: panelItem !== null
  readonly property var interactionTarget: actionButton

  function lightY() { return height / 2 + (sign.m.paper ? 0 : sign.lightRow.dy + sign.m.outer / 2) }
  function lightTag() {
    if (networkReady && mode === 'wifi') return [0xF0928, label || 'Wi-Fi', signal + '%']
    return [0xF0928, ...tooltipText.split(' · ')]
  }
  readonly property var sign: tokens.signFor?.(root) ?? null
  visible: !!sign || networkReady
  implicitWidth: visible ? surface.implicitWidth : 0
  implicitHeight: visible ? (sign ? sign.lightRow.height : bar ? bar.barSize : 28) : 0

  function childPanelWidget(pluginId) {
    const id = String(pluginId || "")
    return id === moduleName || id === "omarchy.network" ? root : null
  }

  function ownsPanelWidget(owner) { return owner === root }

  function compactRate(bytesPerSecond) {
    const value = Math.max(0, Number(bytesPerSecond) || 0)
    if (value >= 1024 * 1024 * 1024)
      return (value / (1024 * 1024 * 1024)).toFixed(value < 10 * 1024 * 1024 * 1024 ? 1 : 0) + "G"
    if (value >= 1024 * 1024)
      return (value / (1024 * 1024)).toFixed(value < 10 * 1024 * 1024 ? 1 : 0) + "M"
    if (value >= 1024)
      return (value / 1024).toFixed(value < 10 * 1024 ? 1 : 0) + "K"
    return "0K"
  }

  function v1Rate(bytesPerSecond) {
    const mebibytes = Math.max(0, Number(bytesPerSecond) || 0) / (1024 * 1024)
    const value = mebibytes < 10 ? mebibytes.toFixed(2) : mebibytes.toFixed(1)
    return value.padStart(5, " ") + "M"
  }

  function appendTrafficSample() {
    if (mode !== "ethernet") return
    const nextDownload = downloadHistory.slice()
    const nextUpload = uploadHistory.slice()
    nextDownload.push(downloadRate)
    nextUpload.push(uploadRate)
    while (nextDownload.length > trafficHistoryLimit) nextDownload.shift()
    while (nextUpload.length > trafficHistoryLimit) nextUpload.shift()
    downloadHistory = nextDownload
    uploadHistory = nextUpload
  }

  function resetTrafficHistory() {
    downloadHistory = []
    uploadHistory = []
  }

  function releaseSession() {
    if (sessionService && typeof sessionService.endSession === "function")
      sessionService.endSession(root)
    sessionService = null
  }

  function releaseTrafficConsumer() {
    if (trafficService
        && typeof trafficService.endTrafficConsumer === "function")
      trafficService.endTrafficConsumer(root)
    trafficService = null
  }

  function syncTrafficConsumer() {
    const service = networkService
    const nativeDemand = !!service && networkReady && "wiredConnected" in service
    const desired = trafficPresentationVisible && networkReady
      && (nativeDemand ? service.wiredConnected : mode === "ethernet")
      ? service : null
    if (trafficService === desired) {
      trafficRetry.stop()
      return
    }
    releaseTrafficConsumer()
    if (!desired) {
      trafficRetry.stop()
      return
    }
    if (typeof desired.beginTrafficConsumer === "function"
        && desired.beginTrafficConsumer(root) === true) {
      trafficService = desired
      trafficRetry.stop()
    } else {
      trafficRetry.restart()
    }
  }

  function applyPendingPresentation() {
    if (pendingPresentationMode === "") return true
    if (!panelLoaded) return false
    if (pendingPresentationMode === "speed") {
      if ("speedDetailsVisible" in panelItem)
        panelItem.speedDetailsVisible = true
      if (!networkService
          || typeof networkService.runSpeedTest !== "function") return false
      if (networkService.speedTestRunning !== true) {
        if (networkService.speedTestReady !== true
            || networkService.runSpeedTest(root) !== true) return false
      }
    } else if (pendingPresentationMode === "qr") {
      if (typeof panelItem.showQrForConnected !== "function"
          || !panelItem.showQrForConnected()) return false
    }
    pendingPresentationMode = ""
    return true
  }

  function openNetworkPresentation(modeValue) {
    pendingPresentationMode = String(modeValue || "panel")
    presentationAttempts = 0
    if (!opened) open()
    syncPanelLoader()
    if (!applyPendingPresentation()) presentationRetry.restart()
    return true
  }

  function syncPanelLoader() {
    const service = networkService
    popupLoader.source = ""
    if (!opened || !String(popupSource)) {
      pendingPresentationMode = ""
      presentationRetry.stop()
      sessionRetry.stop()
      releaseSession()
      return
    }
    if (!service || !service.ready) {
      sessionRetry.stop()
      releaseSession()
      if (pendingPresentationMode !== "") presentationRetry.restart()
      return
    }
    if (sessionService !== service) {
      releaseSession()
      if (typeof service.beginSession !== "function"
          || service.beginSession(root) !== true) {
        sessionRetry.restart()
        return
      }
      sessionService = service
    }
    sessionRetry.stop()
    popupLoader.setSource(popupSource, {
      anchorItem: surface,
      bar: root.bar,
      ownerWidget: root,
      networkService: service
    })
  }

  function openAndScan() {
    const alreadyOpen = opened
    open()
    return networkService && (alreadyOpen ? networkService.refresh(true) : true)
  }

  onOpenedChanged: syncPanelLoader()
  onTrafficPresentationVisibleChanged: syncTrafficConsumer()
  onNetworkReadyChanged: {
    syncPanelLoader()
    syncTrafficConsumer()
  }
  onNetworkServiceChanged: {
    syncPanelLoader()
    syncTrafficConsumer()
  }
  onPopupSourceChanged: syncPanelLoader()

  Connections {
    target: root.networkService
    ignoreUnknownSignals: true
    function onWiredConnectedChanged() { root.syncTrafficConsumer() }
    function onSpeedTestReadyChanged() {
      if (root.pendingPresentationMode === "speed"
          && !root.applyPendingPresentation()) presentationRetry.restart()
    }
    function onSpeedTestRunningChanged() {
      if (root.pendingPresentationMode === "speed")
        root.applyPendingPresentation()
    }
  }
  onModeChanged: {
    if (mode !== "ethernet") resetTrafficHistory()
    if (!networkService || !("wiredConnected" in networkService)) syncTrafficConsumer()
  }
  Component.onCompleted: syncTrafficConsumer()
  Component.onDestruction: {
    close()
    sessionRetry.stop()
    trafficRetry.stop()
    releaseSession()
    releaseTrafficConsumer()
  }

  Loader {
    id: popupLoader
    onLoaded: {
      root.presentationAttempts = 0
      if (!root.applyPendingPresentation()) presentationRetry.restart()
    }
  }

  Timer {
    id: trafficRetry
    interval: 250
    repeat: false
    onTriggered: root.syncTrafficConsumer()
  }

  Timer {
    id: sessionRetry
    interval: 250
    repeat: false
    onTriggered: root.syncPanelLoader()
  }

  Timer {
    id: presentationRetry
    interval: 100
    repeat: false
    onTriggered: {
      root.presentationAttempts++
      const limit = 300
      if (!root.applyPendingPresentation()
          && root.presentationAttempts < limit) restart()
      else if (root.presentationAttempts >= limit)
        root.pendingPresentationMode = ""
    }
  }

  Timer {
    id: trafficSample
    interval: 2000
    repeat: true
    running: root.mode === "ethernet" && !root.v2Presentation && !root.sign
      && root.trafficPresentationVisible
    onTriggered: root.appendTrafficSample()
  }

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
        : root.sign?.m.paper ? paper : root.sign ? signalSign
        : root.displayMode === "icon" ? compactContent
        : root.displayMode === "text" ? textContent : fullContent
    }

    Ui.WidgetButton {
      id: actionButton
      anchors.fill: parent
      bar: root.networkReady ? root.bar : null
      text: " "
      keepSpace: true
      horizontalMargin: 0
      verticalPadding: 0
      fixedWidth: surface.width
      fixedHeight: surface.height
      tooltipText: root.tooltipText
      onWheelMoved: delta => root.sign?.scrollBy(delta)
      onPressed: function(button) {
        if (button === Qt.RightButton) root.openAndScan()
        else root.toggle()
      }
    }
  }

  Component {
    id: fullContent

    Loader {
      sourceComponent: root.tokens.v2Shell !== true
        ? v1FullContent : v2FullContent
    }
  }

  Component {
    id: v1FullContent

    Presentation.InkRow {
      optical: !root.bar || !root.bar.vertical
      spacing: 5

      Presentation.BarGlyph {
        symbol: false
        barText: true
        referencePixelSize: 12
        anchors.verticalCenter: parent.verticalCenter
        text: "NET"
        color: Qt.rgba(root.widgetInk.r, root.widgetInk.g, root.widgetInk.b,
          root.tokens.glassLabelAlpha || (root.mode === "none" ? 0.7 : 0.6))
        font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
        font.pixelSize: root.tokens.labelSize
        font.letterSpacing: 0.5
        renderType: Text.NativeRendering
      }

      Canvas {
        id: v1TrafficChart
        visible: root.mode === "ethernet"
        anchors.verticalCenter: parent.verticalCenter
        width: visible ? 36 : 0
        height: 14

        function paintSeries(context, values, tint, maximum,
            fillOpacity, strokeWidth) {
          if (!Array.isArray(values) || values.length < 2) return
          const points = []
          for (let index = 0; index < values.length; index++) {
            points.push({
              x: index * width / Math.max(1, root.trafficHistoryLimit - 1),
              y: height - (Math.max(0, Number(values[index]) || 0)
                / maximum) * height
            })
          }
          context.beginPath()
          context.moveTo(points[0].x, height)
          context.lineTo(points[0].x, points[0].y)
          for (let index = 1; index < points.length; index++) {
            const midpoint = (points[index - 1].x + points[index].x) / 2
            context.bezierCurveTo(midpoint, points[index - 1].y,
              midpoint, points[index].y, points[index].x, points[index].y)
          }
          context.lineTo(points[points.length - 1].x, height)
          context.closePath()
          context.fillStyle = Qt.rgba(tint.r, tint.g, tint.b, fillOpacity)
          context.fill()
          context.beginPath()
          context.moveTo(points[0].x, points[0].y)
          for (let index = 1; index < points.length; index++) {
            const midpoint = (points[index - 1].x + points[index].x) / 2
            context.bezierCurveTo(midpoint, points[index - 1].y,
              midpoint, points[index].y, points[index].x, points[index].y)
          }
          context.strokeStyle = tint
          context.lineWidth = strokeWidth
          context.lineCap = "round"
          context.lineJoin = "round"
          context.stroke()
        }

        onPaint: {
          const context = getContext("2d")
          context.clearRect(0, 0, width, height)
          let maximum = 1
          for (let index = 0; index < root.downloadHistory.length; index++)
            maximum = Math.max(maximum, Number(root.downloadHistory[index]) || 0)
          for (let index = 0; index < root.uploadHistory.length; index++)
            maximum = Math.max(maximum, Number(root.uploadHistory[index]) || 0)
          maximum *= 1.15
          paintSeries(context, root.downloadHistory,
            root.widgetInk, maximum, 0.12, 1.5)
          paintSeries(context, root.uploadHistory,
            root.widgetInk, maximum, 0.10, 1.0)
        }

        Connections {
          target: root
          function onDownloadHistoryChanged() { v1TrafficChart.requestPaint() }
          function onUploadHistoryChanged() { v1TrafficChart.requestPaint() }
          function onWidgetInkChanged() { v1TrafficChart.requestPaint() }
        }

        Component.onCompleted: requestPaint()
      }

      Column {
        visible: root.mode === "ethernet"
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0

        Text {
          width: 54
          height: 11
          text: "↓" + root.v1Rate(root.downloadRate)
          color: root.widgetInk
          font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
          font.pixelSize: 10
          horizontalAlignment: Text.AlignRight
          verticalAlignment: Text.AlignVCenter
          renderType: Text.NativeRendering
        }

        Text {
          width: 54
          height: 11
          text: "↑" + root.v1Rate(root.uploadRate)
          color: root.widgetInk
          font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
          font.pixelSize: 10
          horizontalAlignment: Text.AlignRight
          verticalAlignment: Text.AlignVCenter
          renderType: Text.NativeRendering
        }
      }

      Presentation.BarGlyph {
        optical: !root.bar || !root.bar.vertical
        nativeText: connectionIcon(root.mode, root.signal)
        visible: root.mode === "wifi"
        anchors.verticalCenter: parent.verticalCenter
        text: root.stateGlyph
        color: root.widgetInk
        font.pixelSize: 14
      }

      Presentation.BarGlyph {
        symbol: false
        barText: true
        referencePixelSize: 12
        anchors.verticalCenter: parent.verticalCenter
        visible: root.mode === "wifi"
        text: root.label
        color: root.widgetInk
        font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
        font.pixelSize: root.tokens.labelSize
        font.letterSpacing: 1
        renderType: Text.NativeRendering
      }
    }
  }

  Component {
    id: v2FullContent

    Presentation.InkRow {
      optical: !root.bar || !root.bar.vertical
      digitSlots: false
      inkGap: root.tokens.inkSpacing ? root.tokens.contentGap : -1
      boundLastAdvance: true
      spacing: 4

      Presentation.BarGlyph {
        optical: !root.bar || !root.bar.vertical
        nativeText: connectionIcon(root.mode, root.signal)
        visible: root.mode === "wifi"
        anchors.verticalCenter: parent.verticalCenter
        text: root.stateGlyph
        color: root.widgetInk
        font.pixelSize: 15
        Behavior on color { ColorAnimation { duration: 160 } }
      }

      Presentation.BarGlyph {
        optical: !root.bar || !root.bar.vertical
        nativeText: connectionIcon(root.mode, root.signal)
        visible: root.mode !== "wifi"
        anchors.verticalCenter: parent.verticalCenter
        text: root.stateGlyph
        color: root.mode === "ethernet" ? root.widgetInk
          : Qt.rgba(root.widgetInk.r, root.widgetInk.g, root.widgetInk.b, 0.65)
        font.pixelSize: root.mode === "ethernet" ? 14 : 15
        Behavior on color { ColorAnimation { duration: 160 } }
      }

      BoundedLabel {
        visible: root.mode === "wifi"
        anchors.verticalCenter: parent.verticalCenter
        maximumWidth: 88
        text: root.label !== "" ? root.label : "Wi-Fi"
        color: root.widgetInk
        font.family: root.v2MonoFont
        font.pixelSize: 11
        elide: Text.ElideRight
        renderType: Text.NativeRendering
      }

      Item {
        visible: root.mode === "ethernet"
        anchors.verticalCenter: parent.verticalCenter
        width: visible ? 16 : 0
        height: 20

        readonly property real downloadLevel: Math.min(1,
          Math.log(1 + root.downloadRate / 1024) / Math.log(1 + 100 * 1024))
        readonly property real uploadLevel: Math.min(1,
          Math.log(1 + root.uploadRate / 1024) / Math.log(1 + 100 * 1024))

        V2TrafficMeter {
          anchors.fill: parent
          rxLevel: parent.downloadLevel
          txLevel: parent.uploadLevel
          ink: root.widgetInk
        }
      }
    }
  }

  component BoundedLabel: Presentation.IconText {
    id: boundedLabel
    barText: true

    required property real maximumWidth

    width: visible ? Math.min(maximumWidth, labelMetrics.advanceWidth) : 0

    TextMetrics {
      id: labelMetrics
      font: boundedLabel.font
      text: boundedLabel.text
    }
  }

  component V2TrafficMeter: Item {
    required property real rxLevel
    required property real txLevel
    required property color ink
    width: 16
    height: 20

    Text {
      x: 0
      y: 0
      width: 8
      height: 8
      text: "RX"
      color: Qt.rgba(parent.ink.r, parent.ink.g, parent.ink.b, 0.72)
      font.family: root.v2MonoFont
      font.pixelSize: 7
      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignVCenter
      renderType: Text.NativeRendering
      Behavior on color { ColorAnimation { duration: 160 } }
    }

    Column {
      x: 2
      y: 8
      spacing: 1
      Repeater {
        model: 4
        delegate: Rectangle {
          required property int index
          width: 4
          height: 2
          radius: 1
          color: parent.parent.rxLevel > index / 4
            ? parent.parent.ink
            : Qt.rgba(parent.parent.ink.r, parent.parent.ink.g,
                parent.parent.ink.b, 0.18)
          Behavior on color { ColorAnimation { duration: 160 } }
        }
      }
    }

    Column {
      x: 10
      y: 1
      spacing: 1
      Repeater {
        model: 4
        delegate: Rectangle {
          required property int index
          width: 4
          height: 2
          radius: 1
          color: parent.parent.txLevel > (3 - index) / 4
            ? parent.parent.ink
            : Qt.rgba(parent.parent.ink.r, parent.parent.ink.g,
                parent.parent.ink.b, 0.18)
          Behavior on color { ColorAnimation { duration: 160 } }
        }
      }
    }

    Text {
      x: 8
      y: 13
      width: 8
      height: 8
      text: "TX"
      color: Qt.rgba(parent.ink.r, parent.ink.g, parent.ink.b, 0.72)
      font.family: root.v2MonoFont
      font.pixelSize: 7
      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignVCenter
      renderType: Text.NativeRendering
      Behavior on color { ColorAnimation { duration: 160 } }
    }
  }

  Component {
    id: compactContent

    Presentation.BarGlyph {
      optical: !root.bar || !root.bar.vertical
      nativeText: connectionIcon(root.mode, root.signal)
      text: root.stateGlyph
      color: root.mode === "none"
        ? Qt.rgba(root.widgetInk.r, root.widgetInk.g, root.widgetInk.b, 0.65)
        : root.widgetInk
      font.pixelSize: root.mode === "none" ? 15 : 14
    }
  }

  Component {
    id: textContent

    BoundedLabel {
      maximumWidth: Commons.Style.space(128)
      text: root.displayLabel
      color: root.widgetInk
      font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
      font.pixelSize: root.tokens.labelSize
      font.letterSpacing: root.mode === "wifi" ? 1 : 0
      elide: Text.ElideRight
      maximumLineCount: 1
      renderType: Text.NativeRendering
    }
  }

  Component { id: paper; Presentation.PaperSign { provider: root; glyph: connectionIcon(root.mode, root.signal); faint: root.mode === 'none' } }
  Component {
    id: signalSign
    Presentation.LightCell {
      id: link
      m: root.sign.m
      open: root.opened
      implicitWidth: root.sign.hitWidth
      implicitHeight: root.sign.lightRow.height
      readonly property real dotY: root.sign.lightRow.dy + m.outer / 2
      readonly property bool cable: root.backendAvailable && root.mode === "ethernet"
      readonly property bool connecting: root.backendAvailable && (root.networkService.actionKind?.startsWith("connect")
        || root.networkService.deviceSnapshots?.some(d => d.state === "connecting") === true)
      readonly property int level: !root.backendAvailable ? 0 : connecting ? 1
        : root.mode !== "wifi" || root.signal <= 0 ? 0 : root.wifiIcon === "signal_wifi_4_bar" ? 3
        : root.wifiIcon === "network_wifi_1_bar" ? 1 : 2
      Presentation.LightStroke {
        cell: link; visible: link.cable; dy: link.dotY
        line: Qt.vector4d(-m.spacing, 0, m.spacing, 0)
      }
      Presentation.LightStroke {
        cell: link; visible: link.cable; dy: link.dotY
        line: Qt.vector4d(0, 0, 0, -m.stem)
      }
      Repeater {
        model: link.cable ? 0 : 3
        delegate: Presentation.LightStroke {
          required property int index
          cell: link
          dy: link.dotY
          pen: index ? m.stroke : m.point
          radius: index === 2 ? m.outer : index === 1 ? m.inner : 0
          rotation: index ? -45 : 0
          sweep: 0.25
          track: index >= link.level
          lit: track ? 0 : 1
        }
      }
    }
  }
}
