import QtQuick
import Quickshell
import "center" as Center
import "hancore.shibumi.bar/services" as BarServices

ShellRoot {
  id: root

  property int phase: 0
  property var clickTargets: []

  function fail(message) {
    console.error("center-widget-smoke:", message)
    Qt.exit(1)
  }

  function pillSurface(widget) {
    const children = widget ? widget.children || [] : []
    for (const child of children) {
      if (child && "v1AppearanceEnabled" in child
          && "tokenSource" in child) return child
    }
    return null
  }

  component FakeUpdate: Item {
    property var bar: null
    property string moduleName: ""
    property var settings: ({})
    property bool updateAvailable: true
    property int runCount: 0
    property int refreshCount: 0
    visible: updateAvailable
    implicitWidth: 24
    implicitHeight: 35
    function runUpdate() { runCount++ }
    function open() { runCount++ }
    function refresh() { refreshCount++ }
  }

  Component { id: updateComponent; FakeUpdate {} }
  Component { id: drawerComponent; FakeUpdate { property string liveState: "" } }

  QtObject {
    id: registry
    property int revision: 1
    property var widgets: ({
      "omarchy.system-update": ({
        component: updateComponent,
        metadata: { pluginId: "omarchy.system-update" }
      }),
      "omarchy.tray": ({
        component: updateComponent,
        metadata: { pluginId: "omarchy.tray" }
      }),
      "fixture.drawer": ({component: drawerComponent, metadata: {pluginId: "fixture.drawer", displayName: "Drawer Widget"}}),
      "fixture.passive": ({component: updateComponent, metadata: {pluginId: "fixture.passive"}})
    })
  }

  QtObject {
    id: scopedFacade
    readonly property string pluginId: "hancore.shibumi.center"
  }

  QtObject {
    id: absentOwnerBar
    property var pluginRegistry: scopedFacade
    property var barWidgetRegistry: registry
    property var layoutConfig: ({ left: [], center: [], right: [] })
  }

  BarServices.HostWidgetResolver {
    id: absentOwnerResolver
    bar: absentOwnerBar
  }

  QtObject {
    id: missingMetadataRegistry
    property int revision: 1
    property var widgets: ({
      "omarchy.system-update": { component: updateComponent }
    })
  }

  QtObject {
    id: missingMetadataBar
    property var pluginRegistry: scopedFacade
    property var barWidgetRegistry: missingMetadataRegistry
    property var layoutConfig: ({
      left: [], center: [{ id: "hancore.shibumi.center" }], right: []
    })
  }

  BarServices.HostWidgetResolver {
    id: missingMetadataResolver
    bar: missingMetadataBar
  }

  QtObject {
    id: sharedClock
    property date date: new Date(2026, 6, 16, 13, 5, 0)
  }

  QtObject {
    id: sharedStatus
    property bool stayAwake: true
    property bool notificationsSilenced: false
    property bool recording: false
    property int recordingElapsed: 0
    property bool voxtypeActive: false
    property string voxtypeState: "idle"
    property string voxtypeHint: ""
    property int stopCount: 0
    property int modelCount: 0
    property int configCount: 0
    function toggleStayAwake() { stayAwake = !stayAwake; return true }
    function toggleNotifications() { notificationsSilenced = !notificationsSilenced; return true }
    function stopRecording() { stopCount++; return true }
    function openVoxtypeModel() { modelCount++; return true }
    function openVoxtypeConfig() { configCount++; return true }
  }

  QtObject {
    id: sharedWeather
    property string icon: "W"
    property string place: "Berlin"
    property string tempC: "24"
    property string tempF: "75"
    property string feelsC: "23"
    property string feelsF: "73"
    property string description: "Clear"
    property var configuredLocation: ({country:"US"}); property string country: "Germany"
    property string humidity: "54"
    property string windKmh: "12"
    property string windMph: "7"
    property var forecastDays: [
      { date: "2026-07-16", minC: "18", maxC: "27", minF: "64",
        maxF: "81", code: "113", rain: 5 },
      { date: "2026-07-17", minC: "17", maxC: "25", minF: "63",
        maxF: "77", code: "116", rain: 20 }
    ]
    property bool loaded: true
    property bool unavailable: false
    property bool refreshing: false
    function refresh(_force) {}
    function glyphForCode(_code, _night) { return "W" }
  }

  QtObject {
    id: sharedCenter
    property var clock: sharedClock
    property var weather: sharedWeather
  }

  QtObject {
    id: fakeShell
    property var updateService: null
    function firstPartyServiceFor(id) { return id === "omarchy.system-update" ? updateService : null }
    property int weatherSettingCount: 0
    property bool clock12h: false
    property color palette01: "#cc3355"
    function serviceFor(id) {
      if (id === "hancore.shibumi.center") return sharedCenter
      if (id === "hancore.shibumi.status") return sharedStatus
      if (id === "hancore.shibumi.state") return fakeShell
      return null
    }
    function setWidgetSetting(group, module, key, value) {
      if (group === "G8" && module === "omarchy.clock" && key === "clock12h") clock12h = value
      if (group === "G8" && module === "omarchy.weather"
          && key === "unit" && value === "imperial") weatherSettingCount++
      return true
    }
    function paletteColor(id) {
      return id === "color01" ? palette01 : "#000000"
    }
  }

  Center.Service {
    id: serviceEntryPoint
    runtimeWeatherEnabled: false
  }

  QtObject {
    id: fakeBar
    property bool vertical: false
    property int barSize: 35
    property string position: "top"
    property string fontFamily: "monospace"
    property color foreground: "#eeeeee"
    property color barForeground: foreground
    property color background: "#101214"
    property color urgent: "#88bbee"
    property bool foregroundAnimationEnabled: false
    property var activePopout: null
    property var shell: fakeShell
    property var pluginRegistry: scopedFacade
    property var barWidgetRegistry: registry
    property var layoutConfig: ({
      left: [], center: [{ id: "hancore.shibumi.center" }], right: []
    })
    property var clickTargets: root.clickTargets
    property int summonCount: 0
    property var visualTokens: ({
      shellStyle: "shibumi",
      v2Shell: false,
      pillHeight: 24,
      pillRadius: 12,
      pillPaddingX: 9,
      pill: "#332f2f",
      pillBorder: "#555050",
      pillBorderWidth: 1,
      pillShadow: "#000000",
      shadowEnabled: false,
      labelSize: 12,
      captionSize: 10,
      mutedInk: "#999999",
      panelRadius: 8,
      panelBackground: "#101214",
      panelBorder: "#454a50",
      panelBorderWidth: 1,
      tileRadius: 6,
      separator: "#353a40",
      fillIdle: "#15181b",
      fillHover: "#20252a",
      fillActive: "#28323b",
      fillPrimaryHover: "#9cc9ed",
      sumi: "#777777",
      sumiHi: "#aaaaaa",
      ink: fakeBar.foreground,
      paper: fakeBar.background,
      widgetHasFill: function(settings) {
        return settings && settings.color === "color01"
      },
      widgetFillColor: function(settings) {
        return settings && settings.color === "color01"
          ? fakeShell.palette01 : "transparent"
      },
      widgetSurfaceOpacity: function(settings) {
        return settings && settings.surfaceOpacity !== undefined
          ? Number(settings.surfaceOpacity) : 1
      },
      widgetContentColor: function(settings, fallback) {
        return settings && settings.color === "color01"
          && settings.tone === "background" ? fakeBar.background : fallback
      }
    })

    function widgetSettings(_group, module) {
      if (module === "omarchy.weather") return ({ unit: "metric" })
      if (module === "omarchy.system-update") return ({ marker: "G8-update" })
      return ({ clock12h: fakeShell.clock12h })
    }
    function setWidgetSetting(_group, _module, _key, _value) { return true }
    function registeredWidgetComponent(id) {
      return scopedResolver.componentFor(id)
    }
    function registeredEmbeddedWidgetComponent(ownerId, id) {
      return scopedResolver.embeddedComponentFor(ownerId, id)
    }
    function registeredWidgetSource(id) {
      return scopedResolver.entryPointUrl(id)
    }
    property string lastCommand: ""
    function run(command) { lastCommand = command }
    function summonBarWidget(_module, _mode) {
      summonCount++
      return true
    }
    function showTooltip(_target, _text) {}
    function hideTooltip(_target) {}
    function registerClickTarget(target) {
      if (root.clickTargets.indexOf(target) < 0)
        root.clickTargets = root.clickTargets.concat([target])
    }
    function unregisterClickTarget(target) {
      root.clickTargets = root.clickTargets.filter(item => item !== target)
    }
    function requestPopout(owner) { activePopout = owner }
    function releasePopout(owner) { if (activePopout === owner) activePopout = null }
    function switchPanelFrom(_owner, _direction) { return false }
  }

  BarServices.HostWidgetResolver {
    id: scopedResolver
    bar: fakeBar
  }

  Center.BarWidget {
    id: center
    bar: fakeBar
    settings: ({
      color: "color01",
      colorMode: "border",
      tone: "background",
      surfaceOpacity: 0.6
    })
    availableWidth: 500
    calendarSource: Qt.resolvedUrl("CenterTestCalendar.qml")
  }

  Center.BarWidget {
    id: secondCenter
    bar: fakeBar
    availableWidth: 500
    calendarSource: Qt.resolvedUrl("CenterTestCalendar.qml")
  }

  Timer {
    interval: 130
    repeat: true
    running: true
    onTriggered: {
      if (root.phase === 0) {
        if (!center.updateBackend)
          return root.fail("scoped center update backend is null")
        if (scopedResolver.componentFor("omarchy.system-update") !== null
            || scopedResolver.embeddedComponentFor(
              "hancore.shibumi.center", "omarchy.system-update")
                !== updateComponent
            || scopedResolver.embeddedComponentFor(
              "hancore.shibumi.center", "omarchy.tray") !== null
            || scopedResolver.embeddedComponentFor(
              "fixture.invalid-owner", "omarchy.system-update") !== null
            || absentOwnerResolver.embeddedComponentFor(
              "hancore.shibumi.center", "omarchy.system-update") !== null
            || missingMetadataResolver.embeddedComponentFor(
              "hancore.shibumi.center", "omarchy.system-update") !== null
            || String(center.updateSource) !== "")
          return root.fail("scoped G8 component admission boundary")
        if (center.stage !== 0 || center.dateText !== "Thu 16"
            || center.centerService !== secondCenter.centerService
            || center.statusService !== secondCenter.statusService
            || !Qt.colorEqual(center.widgetInk, fakeBar.background)
            || !Qt.colorEqual(secondCenter.widgetInk, fakeBar.foreground)
            || Math.abs(center.dateContentColor.r - fakeBar.background.r) > 0.001
            || Math.abs(center.dateContentColor.g - fakeBar.background.g) > 0.001
            || Math.abs(center.dateContentColor.b - fakeBar.background.b) > 0.001
            || Math.abs(center.dateContentColor.a - 0.5) > 0.001
            || !serviceEntryPoint.clock || !serviceEntryPoint.weather
            || serviceEntryPoint.weather.enabled
            || secondCenter.calendarLoaded
            || !center.weatherWidget || !center.indicatorWidget || !center.updateWidget
            || center.weatherWidget.settings.unit !== "metric"
            || center.weatherWidget.weatherService !== sharedWeather
            || center.weatherWidget.implicitWidth !== 20
            || center.indicatorWidget.statusService !== sharedStatus
            || center.indicatorWidget.dndOpticalCenterOffset !== 1
            || center.indicatorWidget.implicitWidth <= 0
            || center.updateWidget.settings.marker !== "G8-update"
            || center.updateWidget.moduleName !== "omarchy.system-update"
            || center.updateWidget.implicitWidth !== 20
            || center.updateWidget.opticalCenterOffset !== 1
            || center.weatherWidget.implicitWidth
              !== center.updateWidget.implicitWidth)
          return root.fail("center children/settings/presentation"
            + " stage=" + center.stage
            + " date=" + center.dateText
            + " weather=" + Boolean(center.weatherWidget)
            + " indicator=" + Boolean(center.indicatorWidget)
            + " update=" + Boolean(center.updateWidget)
            + " indicatorWidth=" + (center.indicatorWidget
              ? center.indicatorWidget.implicitWidth : -1)
            + " hasActive=" + (center.indicatorWidget
              ? center.indicatorWidget.hasActive : false)
            + " updateModule=" + (center.updateWidget
              ? center.updateWidget.moduleName : "missing"))
        if (!center.updateBackend.updateAvailable
            || typeof center.updateBackend.runUpdate !== "function"
            || typeof center.updateBackend.refresh !== "function"
            || !center.updateWidget.visible
            || center.updateBackend.settings.marker !== "G8-update"
            || center.updateWidget.backendWidget !== center.updateBackend
            || center.updateWidget.tooltipText !== "Omarchy update available"
            || center.updateWidget.iconFamily !== "Material Symbols Rounded"
            || center.updateWidget.width <= 0
            || center.updateWidget.height <= 0
            || !center.updateWidget.activate()
            || !center.updateWidget.refresh()
            || center.updateBackend.runCount !== 1
            || center.updateBackend.refreshCount !== 1
            || fakeBar.summonCount !== 0)
          return root.fail("update facade/backend contract")
        fakeShell.updateService = { updateAvailable: false }
        if (center.updateWidget.visible) return root.fail("no pending update")
        fakeShell.updateService = { updateAvailable: true }
        if (!center.updateWidget.visible || center.updateWidget.tooltipText !== "Omarchy update available"
            || !center.updateWidget.activate() || center.updateBackend.runCount !== 2
            || !center.updateWidget.refresh() || fakeBar.lastCommand !== "omarchy-shell omarchy.system-update refresh")
          return root.fail("service update notice and actions")
        if (center.childPanelWidget("omarchy.weather") !== center.weatherWidget
            || center.childPanelWidget("omarchy.indicators") !== null)
          return root.fail("nested panel routing contract")
        center.weatherWidget.panelSource = Qt.resolvedUrl(
          "WeatherPanelTestView.qml")
        center.weatherWidget.togglePanel()
        if (!center.weatherWidget.opened)
          return root.fail("weather panel contract")
      } else if (root.phase === 1) {
        if (!center.weatherWidget.panelLoaded
            || center.weatherWidget.panelItem.weatherService !== sharedWeather)
          return root.fail("lazy V1 weather panel")
        if (!center.weatherWidget.toggleUnit()
            || fakeShell.weatherSettingCount !== 1)
          return root.fail("weather unit setting contract")
        center.stage = 2
        if (center.weatherWidget.panelItem.anchorItem.moduleName !== "omarchy.clock") return root.fail("hidden weather anchor")
        center.weatherWidget.close()
        center.weatherWidget.settings = {}; if (!center.weatherWidget.useImperial) return root.fail("saved country units")
        sharedWeather.configuredLocation = {}; if (center.weatherWidget.useImperial) return root.fail("report country units")
        center.weatherWidget.settings = {unit:"metric"}
        center.open()
      } else if (root.phase === 2) {
        if (!center.opened || !center.calendarLoaded
            || !center.calendarLoaderReady || secondCenter.calendarLoaded)
          return root.fail("lazy calendar open")
        center.stage = 0
        if (!center.calendarLoaderReady) return root.fail("calendar did not follow returning date")
        center.close()
        center.availableWidth = 80
      } else if (root.phase === 3) {
        if (center.opened || center.calendarLoaded || center.stage !== 2)
          return root.fail("calendar close/minimal stage")
        sharedStatus.notificationsSilenced = true
        sharedStatus.recording = true
        sharedStatus.recordingElapsed = 3661
        sharedStatus.voxtypeActive = true
        sharedStatus.voxtypeState = "recording"
        center.availableWidth = 500
      } else if (root.phase === 4) {
        if (!center.indicatorWidget.hasActive
            || center.indicatorWidget.elapsedText() !== "1:01:01"
            || center.indicatorWidget.idleIconFamily !== center.bar.fontFamily
            || center.indicatorWidget.dndIconFamily !== "Material Symbols Rounded"
            || center.indicatorWidget.recordingIconFamily !== center.bar.fontFamily
            || center.indicatorWidget.recordingIconGlyph !== "󰻂"
            || !center.indicatorWidget.customToneActive
            || secondCenter.indicatorWidget.customToneActive
            || !Qt.colorEqual(center.indicatorWidget.recordingIconColor,
              fakeBar.background)
            || !Qt.colorEqual(secondCenter.indicatorWidget.recordingIconColor,
              fakeShell.palette01)
            || center.indicatorWidget.voxtypeIconFamily !== "Material Symbols Rounded"
            || !center.indicatorWidget.toggleStayAwake()
            || sharedStatus.stayAwake
            || !center.indicatorWidget.toggleNotifications()
            || sharedStatus.notificationsSilenced
            || !center.indicatorWidget.stopRecording()
            || !center.indicatorWidget.activateVoxtype(Qt.LeftButton)
            || !center.indicatorWidget.activateVoxtype(Qt.RightButton)
            || sharedStatus.stopCount !== 1
            || sharedStatus.modelCount !== 1
            || sharedStatus.configCount !== 1)
          return root.fail("status indicator state/action contract")
        sharedStatus.recording = false
        sharedStatus.voxtypeActive = false
        sharedStatus.voxtypeState = "idle"
      } else if (root.phase === 5) {
        const surface = root.pillSurface(center)
        if (center.stage !== 0 || center.implicitHeight !== 35
            || !surface || surface.height !== 24
            || Math.abs(surface.y - 6) > 0.01
            || !surface.v1CustomFill
            || surface.renderedSurfaceCount !== 1)
          return root.fail("V1 center pill geometry"
            + " root=" + center.implicitHeight
            + " pill=" + (surface ? surface.height : -1)
            + " y=" + (surface ? surface.y : -1)
            + " fill=" + (surface ? surface.v1CustomFill : false))
        const v2Tokens = ({})
        for (const key in fakeBar.visualTokens)
          v2Tokens[key] = fakeBar.visualTokens[key]
        v2Tokens.shellStyle = "notch"
        v2Tokens.v2Shell = true
        fakeBar.visualTokens = v2Tokens
        fakeBar.barSize = 33
        fakeBar.layoutConfig = Object.assign({}, fakeBar.layoutConfig, {tray: [
          {id: "fixture.drawer", marker: "drawer"}, {id: "fixture.unknown"}, {id: "fixture.passive"},
          {id: "fixture.drawer"}, {id: "hancore.shibumi.center"}, {id: "omarchy.system-update"}
        ]})
      } else {
        const surface = root.pillSurface(center)
        if (center.implicitHeight !== 33
            || !surface || surface.height !== 24
            || Math.abs(surface.y - 5) > 0.01
            || surface.shellPillVisible
            || surface.renderedSurfaceCount !== 0
            || !surface.customDecorated)
          return root.fail("V2 center pill geometry"
            + " root=" + center.implicitHeight
            + " pill=" + (surface ? surface.height : -1)
            + " y=" + (surface ? surface.y : -1)
            + " shellPill=" + (surface
              ? surface.shellPillVisible : true))
        stop()
        const reservation = Qt.createQmlObject('import QtQuick; QtObject { property bool visible: true }', root)
        center.availableWidth = 80
        center.responsiveWidthProvider = () => reservation.visible ? 80 : 500
        center.updateStage()
        const reveal = Qt.createComponent("center-reveal-budget.qml").createObject(root, {workspace: reservation, center: center})
        if (!reveal) return root.fail("reveal helper load")
        reveal.hide(); center.availableWidth = 500
        if (!reveal.checkReveal()) return root.fail("reveal helper")
        fakeBar.visualTokens = Object.assign({}, fakeBar.visualTokens, {v2Shell: false, shellStyle: "shibumi"})
        center.settings = ({displayMode: "icon-only"})
        const clock = Array.from(center.children).reduce((all, c) => all.concat(Array.from(c.children || [])), []).find(c => "clockService" in c)
        if (!center.iconOnly || center.showDate || center.showWeather || !clock || !clock.visible)
          return root.fail("Icon-only keeps clock, hides date/weather")
        fakeBar.vertical = true
        Array.from(clock.children).find(c => "triggerPress" in c).triggerPress(Qt.MiddleButton)
        if (!clock.clock12h) return root.fail("Side clock middle click toggles 12-hour time")
        fakeBar.vertical = false
        const drawer = center.trayWidgets.itemAt(0)
        if (center.trayWidgets.count !== 3 || !drawer || !drawer.item
            || drawer.item.moduleName !== "fixture.drawer" || drawer.item.bar !== fakeBar
            || drawer.displayName !== "Drawer Widget"
            || drawer.item.settings.marker !== "drawer" || drawer.visible
            || center.showIndicators || drawer.width !== 0 || center.shownTrayIds.length !== 2
            || center.trayWidgets.itemAt(2).width !== 0
            || center.trayWidgets.itemAt(1).width !== 0
            || center.trayWidgets.itemAt(1).item !== null)
          return root.fail("tray placement/unknown skip/icon-only contract " + JSON.stringify({
            count: center.trayWidgets.count, item: !!(drawer && drawer.item),
            id: drawer && drawer.item ? drawer.item.moduleName : "", width: drawer ? drawer.width : -1,
            visible: drawer ? drawer.visible : false, indicators: center.showIndicators,
            rowWidth: drawer.parent.implicitWidth, rowVisible: drawer.parent.visible,
            holderWidth: drawer.parent.parent.parent.width, holderVisible: drawer.parent.parent.parent.visible,
            settings: drawer && drawer.item ? drawer.item.settings : null,
            unknownWidth: center.trayWidgets.itemAt(1).width}))
        drawer.openPanel()
        if (drawer.item.runCount !== 1) return root.fail("hidden tray own action")
        const resident = drawer.item, idleWidth = center.needMinimal
        resident.liveState = "Recording"
        if (drawer.width !== 24 || !drawer.visible || center.trayNaturalWidth !== 24) return root.fail("active tray reveal")
        resident.liveState = ""
        if (drawer.item !== resident || drawer.width !== 0 || center.needMinimal !== idleWidth) return root.fail("tray rest unload or width drift")
        fakeBar.layoutConfig = Object.assign({}, fakeBar.layoutConfig, {tray: []})
        Qt.callLater(() => {
          if (center.trayNaturalWidth !== 0 || center.showIndicators || center.needMinimal !== idleWidth)
            return root.fail("empty tray must reserve no width or spacing")
          console.log("center plugin smoke passed")
          Qt.quit()
        })
      }
      root.phase++
    }
  }
}
