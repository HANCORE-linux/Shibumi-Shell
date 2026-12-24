pragma ComponentBehavior: Bound

import QtQuick
import Qt.labs.folderlistmodel
import qs.Commons as Commons
import qs.Ui as Ui
import "CenterLayout.js" as CenterLayout
import "CalendarModel.js" as CalendarModel
import "../hancore.shibumi.state/lib/presentation" as Presentation
import "../hancore.shibumi.state/runtime" as SuiteRuntime

Ui.Panel {
  id: root

  moduleName: "hancore.shibumi.center"
  manageIpc: false
  Presentation.HostTokens { id: hostTokens; bar: root.bar }
  HostWidgetEmbed { id: embed; bar: root.bar; widgetIds: ["omarchy.system-update"].concat(root.trayEntries.map(entry => entry.id)) }
  readonly property var trayEntries: SuiteRuntime.HostContract.trayWidgetEntries(
    bar && "layoutConfig" in bar ? bar.layoutConfig : bar && bar.config ? bar.config.layout : null)
  readonly property var trayWidgets: trayRepeater
  readonly property bool trayEmbedsSettled: {
    for (let i = 0; i < embed.lazySources.count; i++) {
      const source = embed.lazySources.objectAt(i)
      if (!source || source.status !== FolderListModel.Ready) return false
    }
    for (const loader of trayRow.children)
      if ("status" in loader && loader.status === Loader.Loading) return false
    return true
  }
  readonly property var shownTrayIds: shownTrayWidgets.map(loader => loader.modelData.id)
  readonly property var shownTrayWidgets: Array.from(trayRow.children).filter(loader =>
    "item" in loader && loader.item && (typeof loader.item.open === "function"
      || typeof loader.item.openPanel === "function"))
  property url calendarSource: Qt.resolvedUrl("CalendarPanel.qml")
  property real availableWidth: 0
  property var responsiveWidthProvider: null
  property bool layoutBusy: false
  // Start conservatively when the widget is recreated after a provider
  // switch. Starting at the widest stage can make the outer bar hide G9/G10
  // before this widget receives its real center budget, creating a coupled
  // hysteresis trap. A genuinely roomy center expands to stage 0 on the first
  // measured update.
  property int stage: 1
  readonly property var tokens: bar && "visualTokens" in bar
    && bar.visualTokens ? bar.visualTokens : hostTokens
  readonly property color widgetInk: tokens
    && typeof tokens.widgetContentColor === "function"
    ? tokens.widgetContentColor(settings,
      bar ? bar.foreground : Commons.Color.foreground)
    : (bar ? bar.foreground : Commons.Color.foreground)
  readonly property bool v1CustomToneActive: !!(tokens
    && tokens.v2Shell !== true
    && typeof tokens.widgetHasFill === "function"
    && tokens.widgetHasFill(settings))
  readonly property string displayMode: String(
    setting("displayMode", setting("compact", false) ? "icon" : "full"))
  readonly property bool iconOnly: tokens.v2Shell !== true
    && displayMode === "icon-only"
  readonly property bool compact: displayMode === "icon"
  property var centerService: bar && bar.shell
    && typeof bar.shell.serviceFor === "function"
    ? bar.shell.serviceFor("hancore.shibumi.center") : null
  property var statusService: bar && bar.shell
    && typeof bar.shell.serviceFor === "function"
    ? bar.shell.serviceFor("hancore.shibumi.status") : null
  readonly property var clock: centerService ? centerService.clock : null
  readonly property var weather: centerService ? centerService.weather : null
  readonly property date displayDate: clock ? clock.date : new Date()
  readonly property string dateText: CalendarModel.dateLabel(displayDate)
  readonly property bool centered: availableWidth > 0
  readonly property bool side: bar?.vertical === true
  readonly property var light: tokens.lightFor?.(root) ?? null
  readonly property real weatherHeight: showWeather ? weatherView.height : 0
  readonly property real normalSignHeight: light ? weatherHeight + light.longClock + 2 * light.clockPad : 0
  readonly property real normalClockCenter: (normalSignHeight + weatherHeight) / 2
  readonly property real sideClockCenter: implicitHeight - clockWidget.height / 2
  readonly property bool showWeather: side ? weather?.enabled !== false : displayMode === "full" && stage <= 1
  readonly property bool showDate: !side && displayMode === "full" && stage === 0
  readonly property Item clockAnchor: !side && displayMode === "icon" ? scheduleGlyph : clockWidget
  readonly property real weatherNaturalWidth: weatherView.implicitWidth
  readonly property real indicatorNaturalWidth: statusIndicators.implicitWidth
  readonly property real updateNaturalWidth: updateView.implicitWidth
  readonly property real trayNaturalWidth: Math.max(0, Array.from(trayRow.children)
    .reduce((sum, child) => sum + (child.width > 0.5 ? child.width + centerSpacing : 0), 0) - centerSpacing)
  readonly property var statusWidths: [displayMode === "full" ? indicatorNaturalWidth : 0,
    trayNaturalWidth, displayMode === "full" ? updateNaturalWidth : 0].filter(width => width > 0.5)
  readonly property bool showIndicators: !side && statusWidths.length > 0
  readonly property real statusNaturalWidth: statusWidths.reduce((sum, width) => sum + width, 0)
    + Math.max(0, statusWidths.length - 1) * centerSpacing
  readonly property real centerPadding: tokens ? tokens.pillPaddingX : 9
  readonly property bool inkSpacing: tokens && tokens.inkSpacing === true
  readonly property real centerSpacing: inkSpacing ? tokens.textGap : Commons.Style.space(8)
  readonly property real needMinimal: 2 * centerPadding + clockWidget.implicitWidth
    + (iconOnly ? centerSpacing + scheduleGlyph.implicitWidth : 0)
    + (showIndicators ? centerSpacing + statusNaturalWidth : 0)
  readonly property real minimumResponsiveWidth: needMinimal
  readonly property real needCompact: needMinimal
    + (weatherNaturalWidth > 0.5 ? centerSpacing + weatherNaturalWidth : 0)
  readonly property real needNormal: needCompact
    + (dateButton.implicitWidth > 0.5 ? centerSpacing + dateButton.implicitWidth : 0)
  readonly property var weatherWidget: weatherView
  readonly property var indicatorWidget: statusIndicators
  readonly property var updateWidget: updateView
  readonly property var updateBackend: updateLoader.item
  readonly property color dateContentColor: dateButton.foreground
  readonly property bool calendarLoaded: calendarLoader.item !== null
  readonly property bool calendarLoaderReady: calendarLoader.item
    ? calendarLoader.item.ready === true : false
  readonly property var weatherSettings: childSettings("omarchy.weather")
  readonly property var clockSettings: childSettings("omarchy.clock")
  readonly property var updateSettings: childSettings("omarchy.system-update")
  readonly property url updateSource: embed.resolveSource("omarchy.system-update")
  property var updateComponent: String(updateSource) ? null
    : embed.resolveComponent("hancore.shibumi.center", "omarchy.system-update")

  implicitWidth: bar && bar.vertical ? bar.barSize
    : (inkSpacing ? centerRow.implicitWidth : Math.round(centerRow.implicitWidth)) + 2 * centerPadding
  implicitHeight: side ? weatherHeight + clockWidget.height : bar ? bar.barSize : Commons.Style.space(35)

  function childSettings(id) {
    if (bar && typeof bar.widgetSettings === "function")
      return bar.widgetSettings("G8", id)
    return settings && settings[id] && typeof settings[id] === "object"
      ? settings[id] : ({})
  }

  function syncUpdateLoader() {
    embed.syncLoader(updateLoader, updateComponent, updateSource, {
      bar: root.bar, moduleName: "omarchy.system-update", settings: updateSettings
    }, root.bar)
  }

  function injectChild(item, id, childSettingsValue) {
    if (!item) return
    if ("bar" in item) item.bar = bar
    if ("moduleName" in item) item.moduleName = id
    if ("settings" in item) item.settings = childSettingsValue
  }

  function injectChildren() {
    injectChild(updateLoader.item, "omarchy.system-update", updateSettings)
  }

  function scheduleOfficialSync() {
    if (root && !embed.shuttingDown) officialSyncTimer.restart()
  }

  function childPanelWidget(pluginId) {
    const id = String(pluginId || "")
    if (id === "omarchy.clock") return root
    if (id === "omarchy.weather") return weatherView
    return null
  }

  function updateStage() {
    // Defer while reservations or pending savings make layout provisional;
    // never replace the legacy decision value or its animation history.
    if ((typeof responsiveWidthProvider === "function"
        && responsiveWidthProvider() < availableWidth - 0.000001)
        || layoutBusy) {
      restageTimer.restart()
      return
    }
    stage = CenterLayout.nextStage(stage, availableWidth,
      needNormal, needCompact, centered)
  }

  function syncCalendarLoader() {
    if (!opened) {
      calendarLoader.source = ""
      return
    }
    calendarLoader.setSource(calendarSource, {
      anchorItem: Qt.binding(() => root.showDate ? dateButton : root.clockAnchor),
      bar: root.bar,
      ownerWidget: root,
      clockService: root.clock
    })
  }

  onOpenedChanged: syncCalendarLoader()
  onBarChanged: scheduleOfficialSync()
  onUpdateSettingsChanged: injectChildren()
  onUpdateComponentChanged: scheduleOfficialSync()
  onUpdateSourceChanged: scheduleOfficialSync()
  onAvailableWidthChanged: restageTimer.restart()
  onNeedNormalChanged: restageTimer.restart()
  onNeedCompactChanged: restageTimer.restart()
  Component.onCompleted: {
    restageTimer.restart()
    scheduleOfficialSync()
  }
  Component.onDestruction: {
    officialSyncTimer.stop()
    embed.shutdown()
  }

  Timer {
    id: restageTimer
    interval: 80
    onTriggered: root.updateStage()
  }

  Timer {
    id: officialSyncTimer
    interval: 0
    onTriggered: {
      root.syncUpdateLoader()
      root.injectChildren()
    }
  }

  Presentation.PillSurface {
    tokenSource: root.tokens
    bar: root.bar
    settings: root.settings
    v1AppearanceEnabled: true
    visible: !root.side
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    height: root.tokens ? root.tokens.pillHeight : 0
  }

  Row {
    id: centerRow
    width: root.side ? clockWidget.width : implicitWidth
    height: root.side ? clockWidget.height : implicitHeight
    anchors.centerIn: root.light ? null : parent
    anchors.left: root.light ? parent.left : undefined
    anchors.bottom: root.light ? parent.bottom : undefined
    anchors.verticalCenterOffset: root.side && !root.light ? root.weatherHeight / 2 : 0
    spacing: root.centerSpacing

    Item {
      id: weatherHolder
      visible: width > 0.5
      width: !root.side && root.showWeather ? root.weatherNaturalWidth : 0
      height: root.implicitHeight
      clip: !root.inkSpacing || width < root.weatherNaturalWidth
      opacity: root.showWeather ? 1 : 0

      Behavior on width {
        NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
      }
      Behavior on opacity {
        NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
      }

      WeatherWidget {
        id: weatherView
        light: root.light
        visible: !root.side || root.showWeather
        parent: root.side ? root : weatherHolder
        anchors.centerIn: root.light ? null : parent
        anchors.top: root.light ? parent.top : undefined
        anchors.verticalCenterOffset: root.side && !root.light ? -clockWidget.height / 2 : 0
        bar: root.bar
        settings: root.weatherSettings
        panelAnchor: root.showWeather ? weatherView : root.clockAnchor
        weatherService: root.weather
        contentColor: root.widgetInk
      }
    }

    ClockWidget {
      id: clockWidget
      light: root.light
      calendarOpen: root.opened
      visible: root.side || root.displayMode !== "icon"
      onCalendarRequested: root.toggle()
      bar: root.bar
      settings: root.clockSettings
      clockService: root.clock
      contentColor: root.widgetInk
    }

    Presentation.BarGlyph {
      id: scheduleGlyph
      visible: !root.side && (root.displayMode === "icon" || root.iconOnly)
      anchors.verticalCenter: parent.verticalCenter
      text: "schedule"
      color: root.widgetInk
      font.pixelSize: root.tokens && root.tokens.iconSize !== undefined
        ? root.tokens.iconSize : 14
      font.weight: Font.Medium
    }

    Item {
      id: dateHolder
      visible: width > 0.5
      width: root.showDate ? dateButton.implicitWidth : 0
      height: root.implicitHeight
      clip: !root.inkSpacing || width < dateButton.implicitWidth
      opacity: root.showDate ? 1 : 0

      Behavior on width {
        NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
      }
      Behavior on opacity {
        NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
      }

      Ui.WidgetButton {
        id: dateButton
        anchors.centerIn: parent
        anchors.alignWhenCentered: !root.inkSpacing
        bar: root.bar
        text: root.dateText
        labelVisible: root.bar && root.bar.vertical
        fontFamily: root.bar ? root.bar.fontFamily : Commons.Style.font.family
        fontSize: root.tokens ? root.tokens.captionSize : 10
        foreground: Commons.Util.alpha(root.widgetInk, 0.5)
        horizontalMargin: 0
        verticalPadding: 0
        fixedWidth: root.inkSpacing ? dateMetrics.tightBoundingRect.width / 64 : -1
        fixedHeight: root.implicitHeight
        tooltipText: Qt.formatDate(root.displayDate, "dddd, d MMMM yyyy")
        onPressed: function(button) {
          if (button === Qt.RightButton && root.bar) root.bar.run("omarchy-menu-timezone")
          else root.toggle()
        }

        // Preserve the smaller date's raised line box beside the clock.
        TextMetrics {
          id: dateMetrics
          font.family: dateLabel.font.family
          font.pixelSize: dateLabel.font.pixelSize * 64
          text: root.inkSpacing ? dateLabel.text.replace(/\d/g, "0") : dateLabel.text
        }
        Presentation.BarInk { id: datePlacement; target: dateLabel }
        Text {
          id: dateLabel
          transform: Translate {
            x: datePlacement.snapX(0)
            y: datePlacement.snapY(0)
          }
          visible: !dateButton.labelVisible
          anchors.centerIn: parent
          anchors.alignWhenCentered: !root.inkSpacing
          anchors.horizontalCenterOffset: root.inkSpacing
            ? (width - dateButton.width) / 2 - dateMetrics.tightBoundingRect.x / 64 : 0
          textFormat: Text.PlainText
          text: dateButton.text
          color: dateButton.active && dateButton.useActiveColor
            ? dateButton.activeColor : dateButton.foreground
          font.family: dateButton.fontFamily
          font.pixelSize: dateButton.fontSize
          renderType: Text.NativeRendering
          rotation: dateButton.textRotation
          horizontalAlignment: Text.AlignHCenter
          verticalAlignment: Text.AlignVCenter
          Behavior on color {
            enabled: !root.bar || root.bar.foregroundAnimationEnabled
            ColorAnimation { duration: 160 }
          }
        }
      }
    }

    Item {
      id: indicatorHolder
      visible: root.showIndicators || width > 0.5
      width: root.showIndicators ? root.statusNaturalWidth : 0
      height: root.implicitHeight
      clip: !root.inkSpacing || width < root.statusNaturalWidth
      opacity: root.showIndicators ? 1 : 0

      Behavior on width {
        NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
      }
      Behavior on opacity {
        NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
      }

      Row {
        id: statusRow
        anchors.centerIn: parent
        spacing: root.centerSpacing

        StatusIndicators {
          id: statusIndicators
          visible: root.displayMode === "full" && implicitWidth > 0.5
          width: implicitWidth
          height: root.implicitHeight
          bar: root.bar
          statusService: root.statusService
          contentColor: root.widgetInk
          customToneActive: root.v1CustomToneActive
        }

        Row {
          id: trayRow
          width: root.trayNaturalWidth
          height: root.implicitHeight
          visible: width > 0.5
          spacing: root.centerSpacing
          Repeater {
            id: trayRepeater
            model: root.trayEntries
            delegate: Loader {
              id: trayLoader
              required property var modelData
              readonly property url widgetSource: embed.resolveSource(modelData.id)
              readonly property var widgetComponent: String(widgetSource) ? null
                : embed.resolveComponent("hancore.shibumi.center", modelData.id)
              readonly property bool trayActive: !!item && typeof item.liveState === "string" && item.liveState.length > 0
              readonly property var widgetMetadata: {
                const widgets = root.bar && root.bar.barWidgetRegistry ? root.bar.barWidgetRegistry.widgets : null
                return widgets && widgets[modelData.id] ? widgets[modelData.id].metadata : null
              }
              readonly property string displayName: String(widgetMetadata && widgetMetadata.displayName || modelData.id)
              function openPanel() {
                if (!item) return
                if (typeof item.openPanel === "function") item.openPanel()
                else if (typeof item.open === "function") item.open()
              }
              width: trayActive ? item.implicitWidth : 0
              height: root.implicitHeight
              visible: width > 0.5
              function sync() {
                embed.syncLoader(trayLoader, widgetComponent, widgetSource,
                  {bar: root.bar, moduleName: modelData.id, settings: modelData}, root.bar)
                root.injectChild(item, modelData.id, modelData)
              }
              onWidgetSourceChanged: sync()
              onWidgetComponentChanged: sync()
              onModelDataChanged: sync()
              onLoaded: root.injectChild(item, modelData.id, modelData)
              Component.onCompleted: sync()
              Component.onDestruction: embed.releaseLoader(trayLoader)
              Connections { target: root; function onBarChanged() { trayLoader.sync() } }
            }
          }
        }

        SystemUpdateWidget {
          id: updateView
          visible: root.displayMode === "full" && implicitWidth > 0.5
          bar: root.bar
          settings: root.updateSettings
          backendWidget: updateLoader.item
          shellCommand: SuiteRuntime.HostContract.shellCommand
          contentColor: root.widgetInk
        }
      }
    }
  }

  Loader {
    id: updateLoader
    visible: false
    onLoaded: root.injectChildren()
  }

  Loader { id: calendarLoader }
}
