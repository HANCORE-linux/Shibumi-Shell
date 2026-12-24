pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "WeatherLocationModel.js" as WeatherLocationModel
import qs.Commons as Commons
import qs.Ui as Ui
import "../hancore.shibumi.state/lib/presentation" as Presentation

Ui.BarWidget {
  id: root

  moduleName: "omarchy.weather"
  required property var weatherService
  property color contentColor: bar
    ? bar.foreground : Commons.Color.foreground
  property url panelSource: Qt.resolvedUrl("WeatherPanel.qml")
  property bool panelOpen: false
  property Item panelAnchor: root

  readonly property var panelItem: panelLoader.item
  readonly property bool panelLoaded: panelItem !== null
  readonly property bool opened: panelOpen
  readonly property var stateService: bar && bar.shell
    && typeof bar.shell.serviceFor === "function"
    ? bar.shell.serviceFor("hancore.shibumi.state") : null
  readonly property string unitSetting: String(setting("unit", "") || "").toLowerCase()
  readonly property bool useImperial: WeatherLocationModel.shouldUseImperial(unitSetting,
    Quickshell.env("LC_ALL") || Quickshell.env("LC_MEASUREMENT") || Quickshell.env("LANG") || Qt.locale().name,
    weatherService ? (weatherService.configuredLocation || {}).country || weatherService.country : "")
  readonly property string temperature: weatherService
    ? (useImperial ? weatherService.tempF : weatherService.tempC) : ""
  readonly property string unitSuffix: useImperial ? "°F" : "°C"
  readonly property bool trim: !!(bar && bar.visualTokens && bar.visualTokens.inkSpacing)
  readonly property real iconSlotWidth: trim ? weatherIcon.inkWidth : 20
  readonly property string tooltipText: {
    if (!weatherService) return "Weather unavailable"
    if (!weatherService.loaded)
      return weatherService.unavailable ? "Weather offline" : "Loading weather"
    const details = (weatherService.place ? weatherService.place + " · " : "")
      + temperature + unitSuffix
      + (weatherService.description ? " / " + weatherService.description : "")
    return weatherService.unavailable ? "Weather stale · " + details : details
  }

  implicitWidth: bar && bar.vertical ? bar.barSize : iconSlotWidth
  function lightTag() {
    if (!weatherService?.loaded) return [weatherIcon.text.codePointAt(0), tooltipText]
    const icon = weatherService.conditionIcon || weatherService.icon || ''
    return [icon.codePointAt(0), weatherService.description || weatherService.place || 'Weather', temperature + unitSuffix,
      weatherService.description ? weatherService.place : '', weatherService.unavailable ? 'Weather stale' : '']
  }
  function lightY() { return light.weatherAbove }
  property var light: null
  implicitHeight: light ? light.weatherAbove + light.weather - light.clockPad : bar ? bar.barSize : Commons.Style.space(35)

  function refresh() {
    if (weatherService) weatherService.refresh(true)
  }

  function syncPanelLoader() {
    panelLoader.source = ""
    if (!panelOpen || !weatherService || !String(panelSource)) return
    panelLoader.setSource(panelSource, {
      ownerWidget: root,
      weatherService: root.weatherService,
      anchorItem: Qt.binding(() => root.panelAnchor),
      bar: root.bar
    })
  }

  function open() {
    if (!weatherService || !String(panelSource)) return false
    panelOpen = true
    return true
  }

  function close() {
    panelOpen = false
  }

  function toggle() {
    if (panelOpen) close()
    else return open()
    return true
  }

  function togglePanel() {
    return toggle()
  }

  function toggleUnit() {
    return stateService && typeof stateService.setWidgetSetting === "function"
      ? stateService.setWidgetSetting("G8", moduleName, "unit",
          useImperial ? "metric" : "imperial") : false
  }

  function switchPanel(direction) {
    return bar && typeof bar.switchPanelFrom === "function"
      ? bar.switchPanelFrom(root, direction) : false
  }

  function ownsPanelWidget(item) {
    return item === root || item === panelItem
  }

  onPanelOpenChanged: syncPanelLoader()
  onPanelSourceChanged: if (panelOpen) syncPanelLoader()
  onWeatherServiceChanged: if (panelOpen) syncPanelLoader()
  onBarChanged: if (panelOpen) syncPanelLoader()

  Loader {
    active: !!root.light?.paper; anchors.fill: parent; z: 1
    sourceComponent: Presentation.PaperSign {
      provider: root; faint: !root.weatherService?.loaded || !!root.weatherService.unavailable
      glyph: root.weatherService?.conditionIcon || weatherIcon.text || '–'
    }
  }
  Loader {
    active: !!root.light && !root.light.paper
    anchors.fill: parent
    z: 1
    sourceComponent: Presentation.LightCell {
      id: sky
      m: root.light
      open: root.opened
      readonly property string icon: root.weatherService?.loaded
        ? root.weatherService.conditionIcon ?? root.weatherService.icon : ''
      readonly property string kind: !icon ? '' : icon === '\ue30d' ? 'day' : icon === '\ue32b' ? 'night'
        : '\ue32e\ue302\ue33d'.includes(icon) ? 'cloud' : icon === '\ue313' ? 'fog'
        : '\ue327\ue30a\ue31a\ue3ad'.includes(icon) ? 'snow' : icon === '\ue31d' ? 'bolt'
        : '\ue333\ue308\ue318'.includes(icon) ? 'rain' : ''
      Repeater {
        model: ['day','night','bolt'].includes(sky.kind) ? 1 : sky.kind === 'cloud' ? 2 : 3
        delegate: Presentation.LightStroke {
          required property int index
          cell: sky
          pen: corners ? m.boltPen : m.sky
          track: !sky.kind
          lit: track ? 0 : 1
          readonly property bool bars: sky.kind === 'fog' || sky.kind === 'cloud'
          radius: ['day','night'].includes(sky.kind) ? m.sun : 0
          progress: sky.kind === 'night' ? 0.72 : 1
          corners: sky.kind === 'bolt' ? 2 : 0
          dx: bars || radius || corners ? 0 : (index - 1) * m.cloud
          dy: m.weatherAbove - sky.height / 2 + (bars ? (index - (sky.kind === 'fog' ? 1 : 0.5)) * m.mist : 0)
          line: {
            const half = index === 1 ? m.mist : m.cloud
            if (bars) return Qt.vector4d(-half, 0, half, 0)
            if (corners) return m.bolt
            return sky.kind === 'rain' || track ? Qt.vector4d(m.rainX, -m.rainY, -m.rainX, m.rainY) : Qt.vector4d(0,0,0,0)
          }
        }
      }
    }
  }
  Presentation.BarGlyph {
    id: weatherIcon
    visible: !root.light
    optical: !root.bar || !root.bar.vertical
    anchors.centerIn: parent
    width: optical ? parent.width : implicitWidth
    horizontalAlignment: Text.AlignLeft
    text: root.weatherService && root.weatherService.loaded
      ? root.weatherService.icon
      : root.weatherService && root.weatherService.unavailable ? "?" : "·"
    color: root.weatherService && root.weatherService.unavailable
      && !root.weatherService.loaded
      ? Qt.rgba(root.contentColor.r, root.contentColor.g,
          root.contentColor.b, 0.4)
      : root.contentColor
    font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
    font.pixelSize: 14
    renderType: Text.NativeRendering
  }

  Ui.WidgetButton {
    anchors.fill: parent
    anchors.leftMargin: root.trim ? Math.min(0, parent.width - 21) / 2 : 0
    anchors.rightMargin: anchors.leftMargin
    bar: root.bar
    text: " "
    keepSpace: true
    horizontalMargin: 0
    verticalPadding: 0
    tooltipText: root.tooltipText
    onPressed: function(button) {
      if (button === Qt.RightButton || button === Qt.MiddleButton) root.refresh()
      else root.togglePanel()
    }
  }

  Loader { id: panelLoader }
}
