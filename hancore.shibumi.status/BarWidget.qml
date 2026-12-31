pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.SystemTray
import qs.Commons as Commons
import "../hancore.shibumi.state/lib/presentation" as Presentation

Item {
  id: root

  property var bar: null
  property string moduleName: "hancore.shibumi.status"
  property var settings: ({})
  HostWidgetEmbed { id: embed; bar: root.bar; widgetIds: ["hancore.shibumi.update-center", "omarchy.tray"] }
  readonly property url updateSource: embed.resolveSource(
    "hancore.shibumi.update-center")
  readonly property url traySource: embed.resolveSource("omarchy.tray")
  property var updateComponent: String(updateSource) ? null
    : embed.resolveComponent("hancore.shibumi.status", "hancore.shibumi.update-center")
  property var trayComponent: String(traySource) ? null
    : embed.resolveComponent("hancore.shibumi.status", "omarchy.tray")
  property url trayDrawerSource: Qt.resolvedUrl("TrayDrawerPanel.qml")
  property url trayAppMenuSource: Qt.resolvedUrl("TrayAppMenuPanel.qml")
  property url notificationPanelSource: Qt.resolvedUrl("NotificationPanel.qml")
  property bool trayDrawerOpen: false
  property bool trayAppMenuOpen: false
  property var trayAppMenuItem: null
  property var trayAppMenuAnchor: null
  property real trayAppMenuOffset: 0
  property bool notificationPanelOpen: false
  property bool popoutSwitchClosing: false
  property var lifecycleBar: null

  Presentation.HostTokens { id: hostTokens; bar: root.bar }
  readonly property var tokens: bar && "visualTokens" in bar
    && bar.visualTokens ? bar.signPalette ?? bar.visualTokens : hostTokens
  readonly property string displayMode: {
    const value = String(settings && settings.displayMode !== undefined
      ? settings.displayMode : "full")
    return ["full", "icon", "text"].indexOf(value) >= 0 ? value : "full"
  }
  readonly property bool fullMode: displayMode === "full"
  readonly property bool iconMode: displayMode === "icon"
  readonly property bool textMode: displayMode === "text"
  readonly property bool v2Mode: tokens && tokens.v2Shell === true
  readonly property bool trim: tokens.inkSpacing === true
  readonly property int statusActionSlot: trim ? Math.max(21, Commons.Style.space(21)) : Commons.Style.space(22)
  readonly property int horizontalInset: tokens
    && tokens.pillPaddingX !== undefined
    ? Number(tokens.pillPaddingX) || Commons.Style.space(9)
    : Commons.Style.space(9)
  readonly property color widgetInk: tokens
    && typeof tokens.widgetContentColor === "function"
    ? tokens.widgetContentColor(settings,
      bar ? bar.urgent : Commons.Color.accent)
    : (bar ? bar.urgent : Commons.Color.accent)
  readonly property bool v1CustomToneActive: !!(tokens
    && tokens.v2Shell !== true
    && typeof tokens.widgetHasFill === "function"
    && tokens.widgetHasFill(settings))
  readonly property color badgeContrastColor: v1CustomToneActive && tokens
    && typeof tokens.widgetFillColor === "function"
    ? tokens.widgetFillColor(settings)
    : bar ? bar.signPalette?.paper ?? bar.background : Commons.Color.background
  readonly property var updateWidget: updateLoader.item
  readonly property var trayWidget: trayLoader.item
  readonly property var trayCenter: bar && "moduleSlots" in bar
    ? bar.moduleSlots.map(slot => slot.activeItem).find(item => item && "shownTrayWidgets" in item
      && bar.targetWindow(item) === bar.targetWindow(root)) || null : null
  readonly property var trayBarWidgets: light ? light.plugins : trayCenter ? trayCenter.shownTrayWidgets : []
  readonly property string traySummary: [[sideTray.length,'app'], [trayBarWidgets.length,'plugin']]
    .filter(pair => pair[0]).map(([n,name]) => n + ' ' + name + (n === 1 ? '' : 's')).join(' · ')
  readonly property var statusService: bar && bar.shell
    && typeof bar.shell.serviceFor === "function"
    ? bar.shell.serviceFor("hancore.shibumi.status") : null
  readonly property var notificationService: statusService
    ? statusService.notificationService : null
  readonly property var trayDrawerItem: trayDrawerLoader.item
  readonly property var trayAppMenuPanelItem: trayAppMenuLoader.item
  readonly property var notificationPanelItem: notificationPanelLoader.item
  readonly property bool trayDrawerLoaded: trayDrawerItem !== null
  readonly property bool notificationPanelLoaded: notificationPanelItem !== null
  readonly property bool panelLoaded: notificationPanelLoaded
  readonly property bool updatePresented: updateWidget !== null
  readonly property bool trayPresented: light ? !!traySummary : trayView.presented
  readonly property bool notificationPresented: notificationView.presented
  readonly property int pendingCount: notificationView.pendingCount
  readonly property int recentCount: notificationView.recentCount
  readonly property int notificationCount: notificationView.notificationCount
  function lightStatusIcon(kind) { return (kind === 'box' ? updateWidget?.lightAnchor : signs.item?.bell)?.tagIcon }
  readonly property string textLabel: notificationView.tooltipText
  readonly property bool ready: updateWidget !== null || trayWidget !== null
    || notificationService !== null || trayBarWidgets.length > 0
  readonly property bool opened: trayDrawerOpen || trayAppMenuOpen
    || notificationPanelOpen
    || childOpened(updateWidget)
    || childOpened(trayWidget)
  readonly property bool hasVisibleChild:
    fullMode && (updatePresented || trayPresented || notificationPresented)
    || iconMode && notificationPresented
    || textMode && notificationService !== null
  readonly property real childGap: Commons.Style.space(4)
  Presentation.BarInk { id: statusPlacement; target: root }
  // Use unsnapped bearings for V2 so centering cannot feed back into the gaps.
  readonly property real updateSlack: updatePresented && updateWidget.iconSlack !== undefined
    ? updateWidget.iconSlack : 0
  readonly property real trayStart: trayView.pinnedCount
    ? Commons.Style.space(2) + trayView.pinnedIconHorizontalOffset : trayView.drawerSlack
  readonly property real trayEnd: trayView.hasDrawer ? trayView.drawerSlack
    : Commons.Style.space(2) - trayView.pinnedIconHorizontalOffset
  readonly property real startSlack: !trim || textMode ? 0 : fullMode && updatePresented
    ? updateWidget.leadingWidth > 0 ? 0 : updateSlack
    : fullMode && trayPresented ? trayStart : notificationView.iconSlack
  readonly property real endSlack: !trim || textMode ? 0 : notificationPresented
    ? notificationView.iconSlack : trayPresented ? trayEnd : updateSlack
  function contraction(a, b) { return Math.max(0, a + b + childGap - tokens.iconGap) }
  readonly property real iconGapPixels: Math.round(Commons.Style.space(14) * statusPlacement.dpr)
  readonly property rect updateInk: updateWidget && updateWidget.iconInk !== undefined
    ? updateWidget.mapToItem(updateSlot, updateWidget.iconInk) : Qt.rect(0, 0, 0, 0)
  function inkEdge(slot, ink, end) {
    const edge = (statusPlacement.origin.x + horizontalInset + slot.x
      + ink.x + (end ? ink.width : 0)) * statusPlacement.dpr
    return end ? Math.ceil(edge - 1e-7) : Math.floor(edge + 1e-7)
  }
  readonly property real directContraction: fullMode && updatePresented
    && notificationPresented && !trayPresented && updateInk.width > 0
    ? Math.max(0, inkEdge(notificationView, notificationView.iconInk, false)
      - inkEdge(updateSlot, updateInk, true) - iconGapPixels) : 0
  readonly property real updateShift: !fullMode || !updatePresented || (!trim && updateInk.width <= 0) ? 0
    : trim ? trayPresented ? contraction(updateSlack, trayStart)
      : notificationPresented ? contraction(updateSlack, notificationView.iconSlack) : 0
    : (trayPresented ? trayView.pinnedCount > 0
      ? Math.round(Commons.Style.space(3) * statusPlacement.dpr)
      : Math.min(Math.floor(childGap * statusPlacement.dpr),
        Math.max(0, inkEdge(trayView, trayView.drawerInk, false)
          - inkEdge(updateSlot, updateInk, true) - iconGapPixels))
      : Math.ceil(directContraction / 2)) / statusPlacement.dpr
  readonly property real bellShift: !fullMode || !notificationPresented ? 0
    : trim ? trayPresented ? -contraction(trayEnd, notificationView.iconSlack) : 0
    : -(trayPresented ? trayView.drawerCount > 0
      ? Math.min(Math.floor(childGap * statusPlacement.dpr),
        Math.max(0, inkEdge(notificationView, notificationView.iconInk, false)
          - inkEdge(trayView, trayView.drawerInk, true) - iconGapPixels))
      : Math.round(Commons.Style.space(3) * statusPlacement.dpr)
      : Math.floor(directContraction / 2)) / statusPlacement.dpr
  property real spacingSavings: 0
  property bool savingsPending: false
  property bool spacingActive: false
  property real spacingSavingsLeft: -1
  property double spacingSavingsChangedAt: 0
  // Settle after layout: binding width directly to snapped ink feeds the
  // parent's new position back into its own reservation.
  function syncSpacingSavings() {
    if (!root || !spacingActive) return
    const saved = Math.max(0, updateShift - bellShift)
    savingsPending = false
    if (Math.abs(spacingSavings - saved) <= 1e-7) return
    // Deferring alone does not settle it: a centered compact shell moves with
    // its own width, and at fractional scales (1.25x) that move flips the
    // snapped ink edges straight back, resizing the bar every frame. Ignore an
    // immediate return to the value just left.
    const now = Date.now()
    if (!trim && Math.abs(saved - spacingSavingsLeft) <= 1e-7
        && now - spacingSavingsChangedAt < 500) return
    spacingSavingsLeft = spacingSavings
    spacingSavingsChangedAt = now
    spacingSavings = saved
  }
  function scheduleSpacingSavings() {
    savingsPending = true
    Qt.callLater(syncSpacingSavings)
  }
  onUpdateShiftChanged: scheduleSpacingSavings()
  onBellShiftChanged: scheduleSpacingSavings()
  readonly property int presentedCount: fullMode
    ? (updatePresented ? 1 : 0) + (trayPresented ? 1 : 0)
      + (notificationPresented ? 1 : 0)
    : hasVisibleChild ? 1 : 0
  readonly property real contentWidth:
    fullMode
      ? updateSlotWidth + traySlotWidth + notificationSlotWidth
        + Math.max(0, presentedCount - 1) * childGap - spacingSavings
      : textMode ? textStatus.implicitWidth : notificationView.implicitWidth
  readonly property real updateSlotWidth: updatePresented
    ? updateSlot.implicitWidth : 0
  readonly property real traySlotWidth: trayPresented
    ? trayView.implicitWidth : 0
  readonly property real notificationSlotWidth: notificationPresented
    ? notificationView.implicitWidth : 0
  readonly property real trayPinnedIconOffset:
    trayView.pinnedIconHorizontalOffset
  readonly property color trayDrawerIconColor: trayView.drawerIconColor
  readonly property color notificationBadgeColor:
    notificationView.badgeFillColor
  readonly property color notificationBadgeTextColor:
    notificationView.badgeTextColor
  readonly property real notificationIconOffset:
    notificationView.iconHorizontalOffset
  readonly property real updateSlotLayer: updateSlot.z
  readonly property real traySlotLayer: trayView.z
  readonly property real notificationSlotLayer: notificationView.z
  readonly property real notificationBadgeLayer: notificationView.badgeLayer

  readonly property var light: tokens.lightFor?.(root) ?? null
  readonly property var sideTray: light ? trayView.pinnedItems.concat(trayWidget?.drawerItems ?? []) : []
  function needsAttention(item) { return !!item && item.status === Status.NeedsAttention }
  readonly property var activities: !light ? [] : [statusService?.stayAwake && 'cup',
    statusService?.recording && 'rec', statusService?.voxtypeActive && 'mic'].filter(Boolean)
  readonly property var sideSigns: !light ? [] : [updatePresented && 'G3', notificationPresented && 'G3.bell',
    trayPresented && 'G3.tray', ...activities.map(kind => 'G3.' + kind)].filter(Boolean)
  visible: light ? sideSigns.length > 0 : ready && hasVisibleChild
  implicitWidth: light ? bar.barSize : visible ? contentWidth + 2 * horizontalInset - startSlack - endSlack : 0
  // Measure the same seams as Paper before Column's next polish.
  implicitHeight: light?.paper ? sideSigns.reduce((h,key,i) => h + light.trayGap + (i ? light.seam(key) : 0), 0)
    : light ? signs.implicitHeight : visible ? (bar ? bar.barSize : Commons.Style.space(35)) : 0

  function childSettings(id) {
    return bar && typeof bar.widgetSettings === "function"
      ? bar.widgetSettings("G3", id) : ({})
  }

  function persistEmbeddedTraySettings(moduleId, values) {
    const id = String(moduleId || "")
    if (id !== "omarchy.tray" || !values || typeof values !== "object"
        || Array.isArray(values)) return false
    const state = bar && bar.shell
      && typeof bar.shell.serviceFor === "function"
      ? bar.shell.serviceFor("hancore.shibumi.state") : null
    if (!state || typeof state.setWidgetSetting !== "function") return false
    let changed = false
    for (const key in values) {
      if (key === "id"
          || !Object.prototype.hasOwnProperty.call(values, key)) continue
      changed = state.setWidgetSetting("G3", id, key, values[key]) || changed
    }
    return changed
  }

  function injectChild(item, id) {
    if (!item) return
    if ("bar" in item) item.bar = hostProxy
    if ("moduleName" in item) item.moduleName = id
    if ("settings" in item) item.settings = childSettings(id)
    item.opacity = 0
  }

  function injectUpdateChild(item) {
    if (!item) return
    if ("bar" in item) item.bar = root.bar
    if ("moduleName" in item) item.moduleName = "hancore.shibumi.update-center"
    if ("settings" in item)
      item.settings = childSettings("hancore.shibumi.update-center")
    if ("contentColor" in item) item.contentColor = root.widgetInk
  }

  function syncUpdateInk() {
    if (!updateWidget) return
    if ("contentColor" in updateWidget)
      updateWidget.contentColor = root.widgetInk
  }

  function injectChildren() {
    injectUpdateChild(updateWidget)
    injectChild(trayWidget, "omarchy.tray")
  }

  function syncChildren() {
    embed.syncLoader(updateLoader, updateComponent, updateSource, {
      bar: root.bar, moduleName: "hancore.shibumi.update-center",
      settings: childSettings("hancore.shibumi.update-center")
    }, root.bar)
    const trayId = "omarchy.tray"
    embed.syncLoader(trayLoader, trayComponent, traySource, {
      bar: hostProxy, moduleName: trayId, settings: childSettings(trayId)
    }, root.bar)
  }

  function syncTrayDrawerLoader() {
    trayDrawerLoader.source = ""
    if (!trayDrawerOpen || !String(trayDrawerSource)) return
    trayDrawerLoader.setSource(trayDrawerSource, {
      ownerWidget: root,
      trayBackend: trayWidget,
      anchorItem: signs.item?.tray ?? trayView,
      bar: root.bar
    })
  }

  function syncTrayAppMenuLoader() {
    trayAppMenuLoader.source = ""
    if (!trayAppMenuOpen || !trayAppMenuItem || !trayAppMenuAnchor
        || !String(trayAppMenuSource)) return
    trayAppMenuLoader.setSource(trayAppMenuSource, {
      ownerWidget: root,
      trayItem: trayAppMenuItem,
      anchorItem: trayAppMenuAnchor,
      bar: root.bar
    })
  }

  function syncNotificationPanelLoader() {
    notificationPanelLoader.source = ""
    if (!notificationPanelOpen || !notificationService
        || !String(notificationPanelSource)) return
    notificationPanelLoader.setSource(notificationPanelSource, {
      ownerWidget: root,
      notificationService: root.notificationService,
      anchorItem: signs.item?.bell ?? notificationView,
      bar: root.bar
    })
  }

  function childOpened(item) {
    if (!item) return false
    return item.opened === true || item.popupOpen === true
      || item.managePopupOpen === true || item.trayMenuOpen === true
  }

  function open() {
    closeTrayDrawer()
    closeChild(updateWidget)
    closeChild(trayWidget)
    if (!notificationService || !String(notificationPanelSource)) return false
    notificationPanelOpen = true
    return true
  }

  function closeChild(item) {
    if (!item) return
    if (typeof item.close === "function") item.close()
    else {
      if ("opened" in item) item.opened = false
      if ("popupOpen" in item) item.popupOpen = false
      if ("managePopupOpen" in item) item.managePopupOpen = false
      if ("trayMenuOpen" in item) item.trayMenuOpen = false
    }
  }

  function closeTrayDrawer() {
    trayDrawerOpen = false
    closeTrayAppMenu()
    // The host tray menu is a separate popup owned by omarchy.tray. Closing
    // our drawer must close that popup too, otherwise Escape/outside-click
    // can leave the app menu visible without its owning drawer.
    closeChild(trayWidget)
  }

  function trayItemName(item) {
    if (!item) return "Tray App"
    const title = String(item.title || "").trim()
    if (title !== "") return title
    const tooltipTitle = String(item.tooltipTitle || "").trim()
    if (tooltipTitle !== "") return tooltipTitle
    return String(item.id || "Tray App")
  }

  function appMenuOffset(anchor) {
    const fallback = bar?.vertical ? trayView.y + trayView.height / 2 : trayView.x + trayView.width / 2
    if (!anchor || typeof anchor.mapToItem !== "function"
        || typeof root.mapFromItem !== "function") return fallback
    try {
      const globalPoint = anchor.mapToItem(null,
        Number(anchor.width || 0) / 2, Number(anchor.height || 0) / 2)
      const localPoint = root.mapFromItem(null, globalPoint.x, globalPoint.y)
      const offset = bar?.vertical ? localPoint.y : localPoint.x
      return Number.isFinite(offset) ? offset : fallback
    } catch (error) {
      return fallback
    }
  }

  function openTrayAppMenu(item, anchor) {
    if (!item || !item.menu || !anchor || !String(trayAppMenuSource))
      return false
    closeChild(trayWidget)
    trayAppMenuItem = item
    trayAppMenuOffset = appMenuOffset(anchor)
    // Preserve the clicked icon's along-bar coordinate before closing the drawer.
    trayAppMenuAnchor = trayAppMenuBarAnchor
    // V1 popupOpened() makes the drawer and the DBus menu mutually exclusive.
    // Closing only after preserving the coordinate avoids leaving the
    // full-screen drawer layer above the newly opened menu.
    if (!light) trayDrawerOpen = false
    trayAppMenuOpen = true
    return true
  }

  function closeTrayAppMenu() {
    trayAppMenuOpen = false
    trayAppMenuItem = null
    trayAppMenuAnchor = null
    closeChild(trayWidget)
  }

  function closeNotificationPanel() {
    notificationPanelOpen = false
  }

  function toggleTrayDrawer() {
    if (light ? !trayPresented : !trayView.hasDrawer) return false
    if (trayDrawerOpen) {
      closeTrayDrawer()
      return true
    }
    return openTrayDrawer()
  }

  function openTrayDrawer() {
    if (light ? !trayPresented : !trayView.hasDrawer) return false
    closeChild(updateWidget)
    closeNotificationPanel()
    closeTrayAppMenu()
    trayDrawerOpen = true
    return true
  }

  function toggleNotificationDnd() {
    const service = notificationService
    if (!service || typeof service.setDoNotDisturb !== "function") return false
    service.setDoNotDisturb(service.doNotDisturb !== true)
    return true
  }

  function close() {
    closeTrayDrawer()
    closeTrayAppMenu()
    closeNotificationPanel()
    closeChild(updateWidget)
    closeChild(trayWidget)
  }

  function closeForPopoutSwitch() {
    // The incoming owner may be our update child. Only close status surfaces.
    popoutSwitchClosing = true
    // Retire reparented side cards before their loaders defer destruction.
    for (const panel of [trayAppMenuPanelItem, trayDrawerItem, notificationPanelItem])
      if (panel?.lightHost) panel.open = false
    closeTrayDrawer()
    closeNotificationPanel()
    Qt.callLater(function() { root.popoutSwitchClosing = false })
  }

  function toggle() {
    if (notificationPanelOpen) {
      closeNotificationPanel()
      return true
    }
    return open()
  }

  function switchPanel(direction) {
    return bar && typeof bar.switchPanelFrom === "function"
      ? bar.switchPanelFrom(root, direction) : false
  }

  function childPanelWidget(pluginId) {
    const id = String(pluginId || "")
    if (id === "hancore.shibumi.update-center") return updateWidget
    return id === "omarchy.notifications" ? root : null
  }

  function ownsPanelWidget(owner) {
    return !!owner && (owner === root || owner === updateWidget
      || owner === notificationPanelItem
      || owner === trayWidget || owner === trayDrawerItem
      || owner === trayAppMenuPanelItem
      || (trayAppMenuPanelItem && owner === trayAppMenuPanelItem.owner))
  }

  function scheduleChildSync() {
    if (root && !embed.shuttingDown) childSyncTimer.restart()
  }

  onBarChanged: {
    if (bar) lifecycleBar = bar
    else if (lifecycleBar && "tearingDown" in lifecycleBar
        && lifecycleBar.tearingDown === true) {
      if (updateWidget && "registeredBar" in updateWidget)
        updateWidget.registeredBar = null
      if (updateWidget && "bar" in updateWidget) updateWidget.bar = null
      if (trayWidget && "bar" in trayWidget) trayWidget.bar = null
    }
    scheduleChildSync()
    if (trayDrawerOpen) syncTrayDrawerLoader()
    if (notificationPanelOpen) syncNotificationPanelLoader()
  }
  onSettingsChanged: injectChildren()
  onUpdateComponentChanged: scheduleChildSync()
  onUpdateSourceChanged: scheduleChildSync()
  onTrayComponentChanged: scheduleChildSync()
  onTraySourceChanged: scheduleChildSync()
  onTrayDrawerOpenChanged: syncTrayDrawerLoader()
  onTrayDrawerSourceChanged: syncTrayDrawerLoader()
  onTrayWidgetChanged: if (trayDrawerOpen) syncTrayDrawerLoader()
  onTrayAppMenuOpenChanged: syncTrayAppMenuLoader()
  onTrayAppMenuSourceChanged: syncTrayAppMenuLoader()
  onTrayAppMenuItemChanged: if (trayAppMenuOpen) syncTrayAppMenuLoader()
  onTrayAppMenuAnchorChanged: if (trayAppMenuOpen) syncTrayAppMenuLoader()
  onNotificationPanelOpenChanged: syncNotificationPanelLoader()
  onNotificationPanelSourceChanged: syncNotificationPanelLoader()
  onNotificationServiceChanged: if (notificationPanelOpen)
    syncNotificationPanelLoader()

  Connections {
    target: root.bar
    ignoreUnknownSignals: true
    function onLayoutConfigChanged() { root.injectChildren() }
  }

  onWidgetInkChanged: syncUpdateInk()
  onV1CustomToneActiveChanged: syncUpdateInk()
  onBadgeContrastColorChanged: syncUpdateInk()

  Component.onCompleted: {
    spacingActive = true
    scheduleSpacingSavings()
    lifecycleBar = bar
    scheduleChildSync()
  }
  Component.onDestruction: {
    spacingActive = false
    savingsPending = false
    close()
    const dyingBar = bar || lifecycleBar
    if (dyingBar && "tearingDown" in dyingBar
        && dyingBar.tearingDown === true && updateWidget
        && "registeredBar" in updateWidget)
      updateWidget.registeredBar = null
    if (updateWidget && "bar" in updateWidget) updateWidget.bar = null
    if (trayWidget && "bar" in trayWidget) trayWidget.bar = null
    childSyncTimer.stop()
    embed.shutdown()
  }

  QtObject {
    id: trayShellProxy

    readonly property var realShell: root.bar ? root.bar.shell : null

    function updateEntryInline(moduleId, values) {
      if (String(moduleId || "") === "omarchy.tray")
        return root.persistEmbeddedTraySettings(moduleId, values)
      return realShell && typeof realShell.updateEntryInline === "function"
        ? realShell.updateEntryInline(moduleId, values) : false
    }

    function serviceFor(pluginId) {
      return realShell && typeof realShell.serviceFor === "function"
        ? realShell.serviceFor(pluginId) : null
    }

    function firstPartyServiceFor(pluginId) {
      return realShell && typeof realShell.firstPartyServiceFor === "function"
        ? realShell.firstPartyServiceFor(pluginId) : null
    }
  }

  QtObject {
    id: hostProxy

    readonly property var realBar: root.bar
    readonly property bool vertical: realBar ? realBar.vertical === true : false
    readonly property int barSize: realBar ? Number(realBar.barSize) : 35
    readonly property int sizeHorizontal: realBar
      && realBar.sizeHorizontal !== undefined
      ? Number(realBar.sizeHorizontal) : barSize
    readonly property string position: realBar
      ? String(realBar.position || "top") : "top"
    readonly property string fontFamily: realBar
      ? String(realBar.fontFamily || "monospace") : "monospace"
    readonly property color foreground: root.widgetInk
    readonly property color barForeground: foreground
    readonly property color urgent: root.widgetInk
    readonly property color background: realBar
      ? realBar.background : "#111111"
    readonly property var visualTokens: root.tokens
    readonly property bool foregroundAnimationEnabled: realBar
      ? realBar.foregroundAnimationEnabled !== false : false
    readonly property var shell: trayShellProxy
    readonly property var layoutConfig: realBar ? realBar.layoutConfig : ({})
    readonly property var activePopout: realBar ? realBar.activePopout : null
    readonly property var clickTargets: realBar ? realBar.clickTargets : []

    function registerClickTarget(_target) {}
    function unregisterClickTarget(_target) {}
    function showTooltip(_target, _text) {}
    function hideTooltip(_target) {}

    function requestPopout(owner) {
      if (realBar && typeof realBar.requestPopout === "function")
        realBar.requestPopout(owner)
    }

    function releasePopout(owner) {
      if (realBar && typeof realBar.releasePopout === "function")
        realBar.releasePopout(owner)
    }

    function switchPanelFrom(_owner, direction) {
      return realBar && typeof realBar.switchPanelFrom === "function"
        ? realBar.switchPanelFrom(root, direction) : false
    }

    function targetBelongsToWindow(target, window) {
      return realBar && typeof realBar.targetBelongsToWindow === "function"
        ? realBar.targetBelongsToWindow(target, window) : false
    }
  }

  Timer {
    id: childSyncTimer
    interval: 0
    onTriggered: {
      root.syncChildren()
      root.injectChildren()
    }
  }

  Loader {
    id: signs
    active: !!root.light
    width: root.width
    sourceComponent: Column {
      id: status
      readonly property var m: root.light
      Binding { target: root.updateWidget; property: 'lightAnchor'; value: updates; when: !!root.updateWidget }
      readonly property alias bell: bellCell
      readonly property alias tray: trayCell
      component Button: Presentation.LightCell {
        id: button
        m: status.m
        width: status.width
        property real seam: 0
        property string kind: ''
        height: m.trayGap + seam
        signal press(int which)
        function lightY() { return (height + seam) / 2 }
        function tip() {
          return this === updates ? root.updateWidget.tooltipText()
            : this === bellCell ? notificationView.tooltipText : trayView.drawerTooltipText
        }
        property Item tagIcon: !m.paper ? this === updates ? box : this === bellCell ? bell : apps : null
        property int symbolCode: this === updates ? 0xF03D7 : this === trayCell ? 0xF11D9 : bell.hollow ? 0xF0A91 : 0xF009C
        function lightTag() {
          const label = this === updates ? 'Updates' : this === bellCell ? 'Notifications' : 'Tray'
          return [symbolCode, label].concat(this === trayCell ? root.traySummary : tip().split(' · '))
        }
        Loader {
          active: button.m.paper; anchors.fill: parent
          sourceComponent: Item {
            readonly property int count: button === updates ? root.updateWidget?.actualUpdateCount ?? 0
              : button === bellCell ? root.notificationCount : 0
            readonly property bool attention: button === trayCell && root.sideTray.some(root.needsAttention)
            Presentation.LightText {
              printed: true
              text: String.fromCodePoint(button.symbolCode)
              font.family: root.bar.fontFamily; font.weight: Font.Normal; pixels: 17 * button.m.zoom; limit: 20
              x: button.kind ? .25 : 0
              color: button.kind === 'rec' ? root.tokens.warning : parent.attention ? root.tokens.accent
                : button.hovered || button.open ? button.dye?.hot ?? root.tokens.accent : button.dye?.sign ?? root.tokens.ink
              centerY: button.lightY()
            }
            Rectangle {
              visible: parent.count > 0
              x: parent.width/2 + 8.5 - radius; y: button.lightY() - 7 - radius
              width: 8; height: 8; radius: 4; color: root.tokens.plate
              Rectangle { x: 1.5; y: 1.5; width: 5; height: 5; radius: 2.5; color: root.tokens.accent }
            }
          }
        }
        Presentation.BarMouseArea {
          bar: root.bar
          anchors.fill: parent
          anchors.topMargin: button.seam
          acceptedButtons: button.kind === 'rec' ? Qt.LeftButton : Qt.LeftButton | Qt.RightButton
          cursorShape: Qt.PointingHandCursor
          hoverEnabled: true
          onEntered: root.bar.showTooltip(button, button.tip())
          onExited: root.bar.hideTooltip(button)
          onActivated: event => button.press(event.button)
        }
      }
      Button {
        id: updates
        visible: root.updatePresented
        open: !!root.updateWidget?.opened
        onPress: which => root.updateWidget.triggerPress(which)
        Presentation.LightIcon {
          id: box
          cell: updates; kind: 'box'; zoom: .86
          dy: updates.lightY() - parent.height / 2
          level: root.updateWidget?.actualUpdateCount > 0 ? 1 : .5
        }
      }
      Button {
        id: bellCell
        visible: root.notificationPresented
        open: root.notificationPanelOpen
        seam: updates.visible ? m.seam('G3.bell') : 0
        onPress: which => which === Qt.RightButton ? notificationView.dndRequested() : notificationView.toggleRequested()
        Presentation.LightIcon {
          id: bell
          cell: bellCell; kind: 'bell'; zoom: .92
          detail: hollow ? 'dnd' : ''
          readonly property bool hollow: !!root.notificationService?.doNotDisturb
          property real flash: 0
          // The adapter clears and repopulates both models, including at the
          // history limit. Compare arrivals once after the whole rebuild.
          property double newest: -1
          readonly property int count: root.notificationCount
          function arrivals() {
            let stamp = 0
            for (const model of [root.notificationService?.pendingModel, root.notificationService?.pastModel])
              for (let i = 0; i < (model?.count ?? 0); ++i)
                stamp = Math.max(stamp, model.get?.(i)?.timestamp || count)
            if (!cell.m.paper && newest >= 0 && stamp > newest && !hollow && !Commons.Style.reduceMotion) flare.restart()
            newest = Math.max(newest, stamp)
          }
          onCountChanged: Qt.callLater(arrivals)
          Component.onCompleted: arrivals()
          NumberAnimation on flash { id: flare; running: false; from: 1; to: 0; duration: 240; easing.type: Easing.OutCubic }
          scale: .5 + .08 * flash
          level: count ? 1 : .5
        }
      }
      Button {
        id: trayCell
        visible: root.trayPresented
        seam: updates.visible || bellCell.visible ? m.seam('G3.tray') : 0
        Binding { target: trayCell.m; property: 'traySign'; value: trayCell }
        open: root.trayDrawerOpen || root.trayAppMenuOpen || root.trayBarWidgets.some(p => p.opened)
        onPress: trayView.drawerRequested()
        Presentation.LightIcon {
          id: apps
          cell: trayCell; kind: 'apps'; zoom: .81
        }
      }
      Repeater {
        model: root.activities
        delegate: Button {
          id: activity
          required property string modelData
          readonly property var service: root.statusService
          kind: modelData
          symbolCode: kind === 'cup' ? 0xF0176 : kind === 'rec' ? 0xF0EC2 : 0xF036C
          seam: root.sideSigns.indexOf('G3.' + kind) > 0 ? m.seam('G3.' + kind) : 0
          tagIcon: m.paper ? null : icon
          Presentation.LightIcon { id: icon; cell: activity; kind: activity.kind; zoom: kind === 'cup' ? .92 : 1 }
          Binding {
            target: activity.service; property: 'recordingTagOpen'; value: true
            when: activity.kind === 'rec' && root.bar?.tooltipTarget === activity
              && root.bar.targetWindow(activity)?.lightSurface?.visible && root.bar.tooltipShown
          }
          function tip() { return kind === 'cup' ? 'Stay awake' : kind === 'rec' ? 'Recording' : 'Voxtype' }
          function lightTag() {
            if (kind === 'cup') return [symbolCode, tip(), '', 'Click to enable idle lock']
            if (kind === 'mic') return [symbolCode, tip(), service.voxtypeState, service.voxtypeHint]
            const t = service.recordingElapsed, h = Math.floor(t/3600), pad = n => String(n).padStart(2,'0')
            return [symbolCode, tip(), (h ? h+':' : '') + pad(Math.floor(t/60)%60) + ':' + pad(t%60), 'Click to stop']
          }
          onPress: which => {
            root.bar.hideTooltip(activity)
            if (kind === 'cup') service.toggleStayAwake()
            else if (kind === 'rec') service.stopRecording()
            else if (which === Qt.RightButton) service.openVoxtypeConfig()
            else service.openVoxtypeModel()
          }
          Component.onDestruction: root.bar?.hideTooltip(activity)
        }
      }
    }
  }
  Presentation.PillSurface {
    visible: !root.light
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

  Row {
    id: statusRow
    visible: !root.light
    anchors.verticalCenter: parent.verticalCenter
    x: root.horizontalInset - root.startSlack
    transform: Translate { x: -root.updateShift }
    spacing: root.childGap
    z: 2

    Item {
      id: updateSlot
      transform: Translate { x: root.updateShift }
      anchors.verticalCenter: parent.verticalCenter
      visible: root.fullMode && updateLoader.item !== null
      implicitWidth: visible ? root.statusActionSlot
        + (root.updateWidget && "leadingWidth" in root.updateWidget
          ? Number(root.updateWidget.leadingWidth) : 0) : 0
      implicitHeight: updateLoader.implicitHeight
      width: implicitWidth
      height: implicitHeight
      z: 3

      Loader {
        id: updateLoader
        anchors.centerIn: parent
        onLoaded: root.injectUpdateChild(item)
      }
    }

    TrayStatusView {
      id: trayView
      visible: root.fullMode && presented
      bar: root.bar
      trayBackend: root.trayWidget
      contentColor: root.v1CustomToneActive
        ? root.widgetInk : root.bar ? root.bar.signPalette?.ink ?? root.bar.foreground : root.widgetInk
      z: 2
      barWidgetCount: root.trayBarWidgets.length
      onDrawerRequested: root.toggleTrayDrawer()
    }

    NotificationStatusView {
      id: notificationView
      transform: Translate { x: root.bellShift }
      visible: (root.fullMode || root.iconMode) && presented
      bar: root.bar
      contentColor: root.widgetInk
      customToneActive: root.v1CustomToneActive
      badgeContrastColor: root.badgeContrastColor
      slotWidth: root.statusActionSlot
      notificationService: root.notificationService
      z: 1
      onToggleRequested: root.toggle()
      onDndRequested: root.toggleNotificationDnd()
    }

    Item {
      id: textStatus

      visible: root.textMode && root.notificationService !== null
      implicitWidth: statusText.implicitWidth + Commons.Style.space(4)
      implicitHeight: root.bar ? root.bar.barSize : Commons.Style.space(35)
      width: visible ? implicitWidth : 0
      height: implicitHeight
      property bool registered: false

      function syncRegistration() {
        if (!root.bar) return
        if (visible && !registered) {
          root.bar.registerClickTarget(textStatus)
          registered = true
        } else if (!visible && registered) {
          root.bar.unregisterClickTarget(textStatus)
          registered = false
        }
      }

      Connections {
        target: root
        function onTextLabelChanged() { if (textStatusMouse.containsMouse && root.bar) root.bar.showTooltip(textStatus, root.textLabel) }
      }
      onVisibleChanged: syncRegistration()
      Component.onCompleted: syncRegistration()
      Component.onDestruction: if (root.bar && registered)
        root.bar.unregisterClickTarget(textStatus)

      Presentation.IconText {
        id: statusText
        barText: true
        anchors.centerIn: parent
        text: root.textLabel
        color: root.widgetInk
        font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
        font.pixelSize: root.tokens && root.tokens.labelSize !== undefined
          ? root.tokens.labelSize : Commons.Style.font.body
        font.weight: Font.Medium
        renderType: Text.NativeRendering
      }

      MouseArea {
        id: textStatusMouse
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: if (root.bar) root.bar.showTooltip(textStatus, root.textLabel)
        onExited: if (root.bar) root.bar.hideTooltip(textStatus)
        onClicked: function(mouse) {
          if (root.bar) root.bar.hideTooltip(textStatus)
          if (mouse.button === Qt.RightButton) root.toggleNotificationDnd()
          else root.toggle()
        }
      }

      function triggerPress(button) {
        if (button === Qt.RightButton) return root.toggleNotificationDnd()
        return root.toggle()
      }
    }
  }

  Loader {
    id: trayLoader
    visible: !root.light
    enabled: !root.light
    x: statusRow.x + trayView.x
    width: trayView.width
    height: root.height
    opacity: 0
    z: 0
    onLoaded: {
      root.injectChild(item, "omarchy.tray")
    }
  }

  Loader { id: trayDrawerLoader }
  Loader { id: trayAppMenuLoader }

  Item {
    id: trayAppMenuBarAnchor
    x: root.bar?.vertical ? 0 : root.trayAppMenuOffset
    y: root.bar?.vertical ? root.trayAppMenuOffset : 0
    width: root.bar?.vertical ? root.width : 0
    height: root.bar?.vertical ? 0 : root.height
    visible: false
  }
  Loader { id: notificationPanelLoader }
}
