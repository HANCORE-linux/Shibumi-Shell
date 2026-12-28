pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Io as DictationIo
import "status" as Status
import "hancore.shibumi.bar/services" as BarServices
import "hancore.shibumi.state/runtime" as SuiteRuntime
import "fixtures" as Fixtures

ShellRoot {
  id: root

  property bool dictationChecked: false
  Status.Service { id: dictationBackend; runtimeProbesEnabled: false }
  DictationIo.Process {
    id: dictationSetup; running: true
    command: ["bash", "-c", "d=$XDG_RUNTIME_DIR/dictation-bin; mkdir \"$d\"; ln -s /usr/bin/bash \"$d/bash\"; ln -s /usr/bin/setpriv \"$d/setpriv\"; printf '%s\\n' \"$1\" >\"$d/voxtype\"; chmod 700 \"$d/voxtype\"", "fixture", "#!/bin/bash\n[[ \"$*\" == \"status --follow --extended --format json\" ]] || exit 2\nprintf '%s\\n' '{\"alt\":\"recording\",\"tooltip\":\"fixture\"}'\nexec /usr/bin/sleep 0.2"]
    onExited: function(code) { if (code !== 0) return root.fail("dictation fixture setup"); const p = Array.from(dictationBackend.resources).find(p => "command" in p && p.command[0] === "bash"); p.environment = ({ PATH: Quickshell.env("XDG_RUNTIME_DIR") + "/dictation-bin" }); dictationBackend.runtimeProbesEnabled = true; p.running = true }
  }
  Timer { id: dictationCheck; interval: 40; repeat: true; running: true; property int phase: 0
    onTriggered: {
      const p = Array.from(dictationBackend.resources).find(p => "command" in p && p.command[0] === "bash")
      if (dictationCheck.phase === 0 && dictationBackend.voxtypeActive) { if (dictationBackend.voxtypeHint !== "fixture") return root.fail("direct dictation status"); dictationCheck.phase = 1 }
      else if (dictationCheck.phase === 1 && !p.running) { dictationCheck.phase = 2; dictationSetup.command = ["/usr/bin/rm", Quickshell.env("XDG_RUNTIME_DIR") + "/dictation-bin/voxtype"]; dictationSetup.running = true }
      else if (dictationCheck.phase === 2 && !dictationBackend.voxtypeRetryEnabled) {
        if (dictationBackend.voxtypeAvailable || Array.from(dictationBackend.resources).find(t => "interval" in t && t.interval === 60000).running) return root.fail("absent dictation backend retried")
        root.dictationChecked = true; stop()
      }
    }
  }
  property int recordingPhase: 0
  property double recordingChangedAt: 0
  property bool recordingChecked: false
  Status.Service { id: recordingBackend; runtimeProbesEnabled: false }
  FileView { id: recordingMarker; path: Quickshell.env("XDG_RUNTIME_DIR") + "/omarchy-screenrecord-filename"; preload: false; printErrors: false }
  Process { id: recordingChild; command: ["bash", "-c", "exec -a wf-recorder sleep 30"] }
  Timer {
    interval: 40; repeat: true; running: true
    onTriggered: {
      const now = Date.now()
      if (root.recordingPhase === 0) {
        Array.from(recordingBackend.resources).filter(p => "command" in p && p.command[0] === "bash").forEach(p => p.command = ["true"])
        recordingBackend.runtimeProbesEnabled = true; recordingChild.running = true; root.recordingPhase = 1; return
      }
      if (root.recordingPhase === 1) { recordingMarker.setText("fixture"); root.recordingChangedAt = now; root.recordingPhase = 2; return }
      if ((root.recordingPhase === 2 || root.recordingPhase === 4) && now - root.recordingChangedAt > 1100) return root.fail("recording event deadline")
      if (root.recordingPhase === 2 && recordingBackend.recording) { console.log("recording start ms", now - root.recordingChangedAt); root.recordingPhase = 3 }
      if (root.recordingPhase === 3 && now - root.recordingChangedAt >= 2200) {
        if (recordingBackend.recordingElapsed < 1) return root.fail("recording elapsed did not advance")
        recordingChild.signal(15); root.recordingChangedAt = now; root.recordingPhase = 4
      }
      if (root.recordingPhase === 4 && !recordingBackend.recording) { console.log("recording stop ms", now - root.recordingChangedAt); root.recordingChecked = true; stop() }
    }
  }
  property int phase: 0
  property int phaseTicks: 0
  property real initialWidth: 0
  property var clickTargets: []
  property var statusSettings: ({ displayMode: "full" })
  readonly property var scopedStatus: scopedStatusLoader.item
  readonly property var scopedDiagnosticStatus: scopedDiagnosticStatusLoader.item
  property bool groupingPrepared: false
  property bool checkedViewport: false
  function notificationList(item) {
    if (item instanceof ListView) return item
    for (const child of item.children || []) {
      const list = notificationList(child)
      if (list) return list
    }
    return null
  }
  property bool scopedServiceStarted: false
  property int scopedServicePhase: 0
  property int scopedStayAwakeChanges: 0
  property int scopedDndChanges: 0

  function fail(message) {
    console.error("status-widget-smoke:", message)
    Qt.exit(1)
  }

  QtObject {
    id: fakeIdle
    property bool stayAwake: true
    function setIdleEnabled(enabled) {
      stayAwake = !enabled
    }
  }

  ListModel {
    id: pendingNotifications
    ListElement {
      app: "Fixture"
      appIcon: ""
      summary: "Pending"
      body: "Pending body"
      image: ""
      timestamp: 1
    }
    ListElement {
      app: "Fixture"
      appIcon: ""
      summary: "Pending two"
      body: "Pending body two"
      image: ""
      timestamp: 2
    }
    ListElement {
      app: "Fixture"
      appIcon: ""
      summary: "Pending three"
      body: "Pending body three"
      image: ""
      timestamp: 3
    }
  }

  ListModel {
    id: pastNotifications
    ListElement {
      app: "Fixture"
      appIcon: ""
      summary: "Recent"
      body: "Recent body"
      image: ""
      timestamp: 4
    }
  }

  QtObject {
    id: fakeNotifications
    property bool doNotDisturb: false
    property var pendingModel: pendingNotifications
    property var popupModel: pendingNotifications
    property var focusedApps: []
    function focusApp(entry) { focusedApps = focusedApps.concat([entry.app]) }
    function invokePopupDefault(index) { dismissPendingCount += index + 1 }
    property var pastModel: pastNotifications
    property int dndToggleCount: 0
    property int markAllSeenCount: 0
    property int dismissPendingCount: 0
    function setDoNotDisturb(value) {
      doNotDisturb = value === true
      dndToggleCount++
    }
    function markAllSeen() { markAllSeenCount++ }
    function dismissPending(_index) { dismissPendingCount++ }
    function dismissPast(_index) {}
    function clearPast() { pastModel.clear() }
  }

  QtObject {
    id: fakeState
    property var writes: []
    function paletteColor(id) { return id === "color01" ? "#e85d74" : "#4477cc" }

    function setWidgetSetting(groupId, moduleId, key, value) {
      writes = writes.concat([{
        groupId: String(groupId || ""),
        moduleId: String(moduleId || ""),
        key: String(key || ""),
        value: JSON.parse(JSON.stringify(value))
      }])
      return true
    }
  }

  QtObject {
    id: fakeShell
    property var statusFacade: null
    function serviceFor(id) {
      if (id === "hancore.shibumi.state") return fakeState
      if (id === "hancore.shibumi.status") return statusFacade
      return null
    }
    function firstPartyServiceFor(id) {
      if (id === "omarchy.idle") return fakeIdle
      if (id === "omarchy.notifications") return fakeNotifications
      return null
    }
  }

  QtObject {
    id: actionRecorder
    property var commands: []
    function run(command) {
      commands = commands.concat([command.slice()])
      return true
    }
  }

  QtObject {
    id: leasedIdleA
    property bool stayAwake: true
    property int setCalls: 0
    function setIdleEnabled(value) {
      stayAwake = value !== true
      setCalls++
    }
  }

  QtObject {
    id: leasedNotificationsA
    property bool doNotDisturb: true
    property int setCalls: 0
    function setDoNotDisturb(value) {
      doNotDisturb = value === true
      setCalls++
    }
  }

  QtObject {
    id: leasedIdleB
    property bool stayAwake: false
    property int setCalls: 0
    function setIdleEnabled(value) {
      stayAwake = value !== true
      setCalls++
    }
  }

  QtObject {
    id: leasedNotificationsB
    property bool doNotDisturb: false
    property int setCalls: 0
    function setDoNotDisturb(value) {
      doNotDisturb = value === true
      setCalls++
    }
  }

  QtObject {
    id: leasedBarHostA
    readonly property string pluginId: "hancore.shibumi.bar"
    function firstPartyServiceFor(id) {
      if (id === "omarchy.idle") return leasedIdleA
      if (id === "omarchy.notifications") return leasedNotificationsA
      return null
    }
  }

  QtObject {
    id: leasedBarHostB
    readonly property string pluginId: "hancore.shibumi.bar"
    function firstPartyServiceFor(id) {
      if (id === "omarchy.idle") return leasedIdleB
      if (id === "omarchy.notifications") return leasedNotificationsB
      return null
    }
  }

  Item {
    id: leasedBarOwner
    property var providerHost: leasedBarHostA
    SuiteRuntime.Provider {
      id: leasedBarProvider
      pluginId: "hancore.shibumi.bar"
      implementationVersion: "0.3.4"
      owner: leasedBarOwner
      host: leasedBarOwner.providerHost
      manifest: ({ id: "hancore.shibumi.bar",
        version: "0.3.4", kinds: ["bar"] })
    }
  }

  QtObject {
    id: rawScopedStatusShell
    readonly property string pluginId: "hancore.shibumi.status"
    function serviceFor(_id) { return null }
    function firstPartyServiceFor(_id) { return null }
  }

  Loader {
    id: scopedDiagnosticStatusLoader
    active: root.scopedServiceStarted
    sourceComponent: Component {
      Status.Service {
        shell: rawScopedStatusShell
        manifest: ({ id: "hancore.shibumi.status",
          version: "0.3.4", kinds: ["service"] })
        actionRunner: actionRecorder
        runtimeProbesEnabled: false
      }
    }
  }

  Connections {
    target: root.scopedDiagnosticStatus
    function onStayAwakeChanged() { root.scopedStayAwakeChanges++ }
    function onNotificationsSilencedChanged() { root.scopedDndChanges++ }
  }

  Status.Service {
    id: statusService
    shell: fakeShell
    actionRunner: actionRecorder
    runtimeProbesEnabled: false
  }

  Component.onCompleted: fakeShell.statusFacade = statusService

  QtObject {
    id: fakeBar
    property bool vertical: false
    property int barSize: 35
    property string fontFamily: "monospace"
    property color foreground: "#eeeeee"
    property color barForeground: foreground
    property color background: "#111111"
    property color urgent: "#88bbee"
    property bool foregroundAnimationEnabled: false
    property var activePopout: null
    property var shell: fakeShell
    property var layoutConfig: ({ left: [], center: [], right: [] })
    property var clickTargets: root.clickTargets
    property var barWidgetRegistry: null
    property var moduleSlots: []
    function targetWindow(item) { return item.objectName === "other" ? 1 : 2 }
    property var visualTokens: ({
      shellStyle: "full",
      v2Shell: true,
      pillHeight: 24,
      pillRadius: 12,
      pillPaddingX: 9,
      pill: "#332f2f",
      pillBorder: "#555050",
      pillBorderWidth: 1,
      pillShadow: "#000000",
      shadowEnabled: false,
      widgetHasFill: function(settings) {
        return settings && settings.color === "color05"
      },
      widgetFillColor: function(settings) {
        return settings && settings.color === "color05"
          ? "#cc8844" : "transparent"
      },
      widgetSurfaceOpacity: function(settings) {
        return settings && settings.surfaceOpacity !== undefined
          ? Number(settings.surfaceOpacity) : 1
      },
      widgetContentColor: function(settings, fallback) {
        return settings && settings.color === "color05"
          && settings.tone === "background" ? fakeBar.background : fallback
      }
    })

    function widgetSettings(group, module) {
      return group === "G3" ? ({
        marker: module,
        layoutRevision: Number(layoutConfig.revision || 0)
      }) : ({})
    }
    function registerClickTarget(target) {
      if (root.clickTargets.indexOf(target) < 0)
        root.clickTargets = root.clickTargets.concat([target])
    }
    function unregisterClickTarget(target) {
      root.clickTargets = root.clickTargets.filter(item => item !== target)
    }
    function showTooltip(_target, _text) {}
    function hideTooltip(_target) {}
    function requestPopout(owner) {
      const previous = activePopout
      activePopout = owner
      if (!previous || previous === owner) return
      if (typeof previous.closeForPopoutSwitch === "function") previous.closeForPopoutSwitch()
      else previous.close()
    }
    function releasePopout(owner) { if (activePopout === owner) activePopout = null }
    function switchPanelFrom(_owner, _direction) { return true }
    function targetBelongsToWindow(_target, _window) { return true }
  }

  QtObject {
    id: scopedFacade
    readonly property string pluginId: "hancore.shibumi.status"
  }

  QtObject {
    id: scopedRegistry
    readonly property var widgets: ({
      "hancore.shibumi.update-center": ({
        component: childComponent,
        metadata: { pluginId: "hancore.shibumi.update-center" }
      }),
      "omarchy.tray": ({
        component: childComponent,
        metadata: { pluginId: "omarchy.tray" }
      })
    })
  }

  QtObject {
    id: scopedBar
    property bool vertical: false
    property int barSize: 35
    property string fontFamily: "monospace"
    property color foreground: "#eeeeee"
    property color barForeground: foreground
    property color background: "#111111"
    property color urgent: "#88bbee"
    property bool foregroundAnimationEnabled: false
    property var activePopout: null
    property var shell: fakeShell
    property var pluginRegistry: scopedFacade
    property var barWidgetRegistry: scopedRegistry
    property var layoutConfig: ({
      left: [{ id: "hancore.shibumi.status" }], center: [], right: []
    })
    property var visualTokens: fakeBar.visualTokens
    function registeredWidgetComponent(id) {
      return scopedResolver.componentFor(id)
    }
    function registeredEmbeddedWidgetComponent(ownerId, id) {
      return scopedResolver.embeddedComponentFor(ownerId, id)
    }
    function registeredWidgetSource(id) {
      return scopedResolver.entryPointUrl(id)
    }
    function widgetSettings(group, module) {
      return group === "G3" ? ({ marker: module }) : ({})
    }
    function registerClickTarget(_target) {}
    function unregisterClickTarget(_target) {}
    function showTooltip(_target, _text) {}
    function hideTooltip(_target) {}
    function requestPopout(owner) { activePopout = owner }
    function releasePopout(owner) {
      if (activePopout === owner) activePopout = null
    }
    function switchPanelFrom(_owner, _direction) { return true }
    function targetBelongsToWindow(_target, _window) { return true }
  }

  BarServices.HostWidgetResolver {
    id: scopedResolver
    bar: scopedBar
  }

  QtObject {
    id: unavailableShell
    function firstPartyServiceFor(_id) { return null }
  }

  QtObject {
    id: unavailableBar
    property bool vertical: false
    property int barSize: 35
    property string fontFamily: "monospace"
    property color foreground: "#eeeeee"
    property color background: "#111111"
    property color urgent: "#88bbee"
    property var shell: unavailableShell
    property var barWidgetRegistry: null
    property var visualTokens: fakeBar.visualTokens
    function showTooltip(_target, _text) {}
    function hideTooltip(_target) {}
    function registerClickTarget(_target) {}
    function unregisterClickTarget(_target) {}
  }

  Component {
    id: childComponent
    Fixtures.StatusTestWidget {}
  }

  Loader {
    id: statusLoader
    active: true
    sourceComponent: Component {
      Status.BarWidget {
        bar: fakeBar
        settings: root.statusSettings
        updateComponent: childComponent
        trayComponent: childComponent
        trayDrawerSource: Qt.resolvedUrl("status/TrayDrawerPanel.qml")
        notificationPanelSource: Qt.resolvedUrl("status/NotificationPanel.qml")
      }
    }
  }

  Status.BarWidget {
    id: unavailableStatus
    bar: unavailableBar
    updateComponent: null
    trayComponent: null
  }

  Loader {
    id: scopedStatusLoader
    active: true
    sourceComponent: Component {
      Status.BarWidget { bar: scopedBar }
    }
  }

  function advanceScopedServiceRegression() {
    if (scopedServicePhase === 0) {
      if (!SuiteRuntime.Runtime.ready || !leasedBarProvider.registered) return false
      if (!scopedServiceStarted) {
        scopedServiceStarted = true
        return false
      }
      if (!scopedDiagnosticStatus) return false
      const notifications = scopedDiagnosticStatus.notificationService
      if (scopedDiagnosticStatus.idleService !== leasedIdleA || !notifications)
        return fail("scoped Status did not resolve owner A")
      if (notifications.historyState === "loading") return false
      if (notifications === leasedNotificationsA
          || !scopedDiagnosticStatus.stayAwake
          || !scopedDiagnosticStatus.notificationsSilenced
          || !notifications.historyAvailable
          || !notifications.pastDismissAvailable
          || !notifications.pastClearAvailable
          || notifications.pendingCount !== 0
          || notifications.recentCount !== 0
          || notifications.pendingModel.count !== 0
          || notifications.pastModel.count !== 0)
        return fail("owner A narrow notification capabilities were widened")
      const idleChanges = scopedStayAwakeChanges
      const dndChanges = scopedDndChanges
      if (!scopedDiagnosticStatus.toggleStayAwake()
          || leasedIdleA.setCalls !== 1
          || scopedDiagnosticStatus.stayAwake
          || scopedStayAwakeChanges <= idleChanges
          || !scopedDiagnosticStatus.toggleNotifications()
          || leasedNotificationsA.setCalls !== 1
          || scopedDiagnosticStatus.notificationsSilenced
          || scopedDndChanges <= dndChanges)
        return fail("owner A mutation notifications did not reach Status")
      console.log("status scoped capabilities: lease=A available=true"
        + " idle=" + scopedDiagnosticStatus.stayAwake
        + " dnd=" + scopedDiagnosticStatus.notificationsSilenced
        + " history=true pastDismiss=true pending=0 recent=0")
      leasedBarOwner.providerHost = null
      scopedServicePhase++
      return false
    }
    if (scopedServicePhase === 1) {
      if (leasedBarProvider.registered) return false
      if (scopedDiagnosticStatus.idleService !== null
          || scopedDiagnosticStatus.notificationService !== null
          || scopedDiagnosticStatus.stayAwake
          || scopedDiagnosticStatus.notificationsSilenced)
        return fail("scoped Status retained a withdrawn owner A lease")
      if (scopedDiagnosticStatus.toggleStayAwake()
          || scopedDiagnosticStatus.toggleNotifications()
          || leasedIdleA.setCalls !== 1
          || leasedNotificationsA.setCalls !== 1)
        return fail("withdrawn owner A remained mutable through Status")
      console.log("status scoped capabilities: lease=none available=false"
        + " idle=" + scopedDiagnosticStatus.stayAwake
        + " dnd=" + scopedDiagnosticStatus.notificationsSilenced
        + " history=false pending=0 recent=0")
      leasedBarOwner.providerHost = leasedBarHostB
      scopedServicePhase++
      return false
    }
    if (scopedServicePhase === 2) {
      if (!leasedBarProvider.registered) return false
      const notifications = scopedDiagnosticStatus.notificationService
      if (scopedDiagnosticStatus.idleService !== leasedIdleB || !notifications)
        return fail("scoped Status did not resolve owner B")
      if (notifications.historyState === "loading") return false
      if (scopedDiagnosticStatus.stayAwake
          || scopedDiagnosticStatus.notificationsSilenced
          || !notifications.historyAvailable
          || !notifications.pastDismissAvailable
          || !notifications.pastClearAvailable
          || notifications.pendingCount !== 0
          || notifications.recentCount !== 0
          || notifications.pendingModel.count !== 0
          || notifications.pastModel.count !== 0)
        return fail("owner B narrow notification state was incorrect")
      leasedIdleA.stayAwake = true
      leasedNotificationsA.doNotDisturb = true
      if (scopedDiagnosticStatus.stayAwake
          || scopedDiagnosticStatus.notificationsSilenced)
        return fail("withdrawn owner A still affected Status")
      const idleChanges = scopedStayAwakeChanges
      const dndChanges = scopedDndChanges
      if (!scopedDiagnosticStatus.toggleStayAwake()
          || leasedIdleB.setCalls !== 1
          || !scopedDiagnosticStatus.stayAwake
          || scopedStayAwakeChanges <= idleChanges
          || !scopedDiagnosticStatus.toggleNotifications()
          || leasedNotificationsB.setCalls !== 1
          || !scopedDiagnosticStatus.notificationsSilenced
          || scopedDndChanges <= dndChanges
          || leasedIdleA.setCalls !== 1
          || leasedNotificationsA.setCalls !== 1)
        return fail("owner B mutation notifications did not reach Status")
      console.log("status scoped capabilities: lease=B available=true"
        + " idle=" + scopedDiagnosticStatus.stayAwake
        + " dnd=" + scopedDiagnosticStatus.notificationsSilenced
        + " history=true pastDismiss=true pending=0 recent=0"
        + " oldOwnerIsolated=true")
      console.log("status scoped service lease regression passed")
      scopedServicePhase++
    }
    return true
  }

  Timer {
    interval: 80
    repeat: true
    running: true
    onTriggered: {
      if (!root.advanceScopedServiceRegression()) return
      root.phaseTicks++
      const status = statusLoader.item
      if (root.phase === 0) {
        if (!status || !status.ready || root.phaseTicks < 3) return
        if (!root.scopedStatus || !root.scopedStatus.visible
            || !root.scopedStatus.updateWidget
            || !root.scopedStatus.trayWidget) {
          if (root.phaseTicks < 25) return
          return root.fail("scoped G3 embedded widgets did not load: visible="
            + !!(root.scopedStatus && root.scopedStatus.visible)
            + ", update=" + !!(root.scopedStatus
              && root.scopedStatus.updateWidget)
            + ", tray=" + !!(root.scopedStatus
              && root.scopedStatus.trayWidget))
        }
        if (scopedResolver.componentFor(
              "hancore.shibumi.update-center") !== null
            || scopedResolver.embeddedComponentFor(
              "hancore.shibumi.status", "hancore.shibumi.update-center")
                !== childComponent
            || scopedResolver.embeddedComponentFor(
              "hancore.shibumi.status", "omarchy.tray") !== childComponent
            || scopedResolver.embeddedComponentFor(
              "hancore.shibumi.status", "fixture.not-allowed") !== null)
          return root.fail("scoped G3 component admission boundary")
        if (!status.visible || unavailableStatus.visible
            || !status.updateWidget || !status.trayWidget
            || !status.notificationService || root.clickTargets.length !== 4)
          return root.fail("child lifecycle/readiness: visible=" + status.visible
            + ", unavailable=" + unavailableStatus.visible
            + ", update=" + !!status.updateWidget
            + ", tray=" + !!status.trayWidget
            + ", notifications=" + !!status.notificationService
            + ", trayModule=" + String(status.trayWidget
              ? status.trayWidget.moduleName : "")
            + ", trayPinned=" + Number(status.trayWidget
              ? status.trayWidget.pinnedItems.length : -1)
            + ", trayDrawer=" + Number(status.trayWidget
              ? status.trayWidget.drawerCount : -1)
            + ", clickTargets=" + root.clickTargets.length)
        if (status.updateWidget.moduleName !== "hancore.shibumi.update-center"
            || status.trayWidget.moduleName !== "omarchy.tray"
            || status.updateWidget.settings.marker !== "hancore.shibumi.update-center"
            || status.trayWidget.settings.marker !== "omarchy.tray")
          return root.fail("child identity/settings injection")
        const keptUpdate = status.updateWidget, keptTray = status.trayWidget
        status.bar = null
        const retained = !!status.updateWidget && !!status.trayWidget
          && status.updateWidget === keptUpdate && status.trayWidget === keptTray
        status.bar = fakeBar
        if (!retained) return root.fail("bar handoff unloaded embedded children before sync")
        if (String(status.updateWidget.contentColor).toLowerCase()
            !== "#88bbee")
          return root.fail("initial embedded updater color")
        if (status.childPanelWidget("hancore.shibumi.update-center")
              !== status.updateWidget
            || status.childPanelWidget("omarchy.notifications") !== status
            || !status.ownsPanelWidget(status.updateWidget)
            || status.childPanelWidget("omarchy.tray") !== null)
          return root.fail("nested panel routing")
        if (!status.updatePresented || !status.trayPresented
            || !status.notificationPresented
            || status.notificationService.pendingModel.count !== 3
            || status.pendingCount !== 3 || status.recentCount !== 1
            || status.notificationCount !== 4)
          return root.fail("V1 tray/notification facade state")
        if (!status.v2Mode
            || status.horizontalInset !== 9
            || status.childGap !== 4
            || status.updateSlotWidth !== 22
            || status.traySlotWidth !== 42
            || status.notificationSlotWidth !== 22
            || status.trayPinnedIconOffset !== 1
            || status.notificationIconOffset !== 1
            || status.updateSlotLayer !== 3
            || status.traySlotLayer !== 2
            || status.notificationSlotLayer !== 1
            || status.notificationBadgeLayer !== 10
            || status.implicitWidth !== 112)
          return root.fail("V2 status geometry is not symmetric: inset="
            + Number(status.horizontalInset) + ", gap="
            + Number(status.childGap) + ", slots="
            + JSON.stringify([status.updateSlotWidth,
              status.traySlotWidth, status.notificationSlotWidth])
            + ", trayOffset=" + Number(status.trayPinnedIconOffset)
            + ", bellOffset=" + Number(status.notificationIconOffset)
            + ", width=" + Number(status.implicitWidth))
        statusService.recordingPid = "42"
        if (!statusService.stayAwake
            || !statusService.toggleStayAwake() || fakeIdle.stayAwake
            || statusService.notificationsSilenced
            || !statusService.toggleNotifications()
            || !fakeNotifications.doNotDisturb
            || !statusService.stopRecording()
            || !statusService.openVoxtypeModel()
            || !statusService.openVoxtypeConfig()
            || actionRecorder.commands.length !== 3
            || actionRecorder.commands[0].join("|")
              !== "omarchy-capture-screenrecording|--stop-recording"
            || actionRecorder.commands[1].join("|") !== "omarchy-voxtype-model"
            || actionRecorder.commands[2].join("|") !== "omarchy-voxtype-config")
          return root.fail("shared status service/action contract")
        statusService.updateVoxtype(JSON.stringify({
          alt: "recording",
          tooltip: "Voxtype recording\nModel: base.en"
        }))
        if (!statusService.voxtypeAvailable
            || statusService.voxtypeState !== "recording"
            || statusService.voxtypeHint !== "Voxtype recording"
            || !statusService.voxtypeActive)
          return root.fail("Voxtype recording snapshot mapping")
        statusService.updateVoxtype(JSON.stringify({
          class: "transcribing",
          tooltip: "Voxtype transcribing"
        }))
        if (statusService.voxtypeState !== "transcribing"
            || !statusService.voxtypeActive)
          return root.fail("Voxtype transcribing snapshot mapping")
        statusService.updateVoxtype("not-json")
        if (statusService.voxtypeState !== "idle"
            || statusService.voxtypeHint !== ""
            || statusService.voxtypeActive)
          return root.fail("Voxtype malformed snapshot fallback")
        status.updateWidget.open()
        if (!status.openTrayDrawer() || !status.trayDrawerOpen
            || status.updateWidget.popupOpen)
          return root.fail("tray drawer did not open")

        root.initialWidth = status.implicitWidth
        fakeBar.layoutConfig = ({
          left: [], center: [], right: [], revision: 1
        })
        fakeBar.urgent = "#cc8844"
        root.phase++
        root.phaseTicks = 0
      } else if (root.phase === 1) {
        if (!status.trayDrawerLoaded || root.phaseTicks < 3) return
        if (String(status.updateWidget.contentColor).toLowerCase()
            !== "#cc8844")
          return root.fail("embedded updater color did not follow live theme")
        if (status.trayWidget.settings.layoutRevision !== 1)
          return root.fail("tray settings did not react to host layout changes")
        const drawer = status.trayDrawerItem
        if (drawer.ownerWidget !== status
            || drawer.trayBackend !== status.trayWidget
            || drawer.anchorItem === null
            || drawer.bar !== fakeBar || drawer.barWidgetRows.count !== 0)
          return root.fail("tray drawer injection contract")
        status.trayWidget.togglePin("fixture-drawer")
        if (status.trayWidget.pinToggleCount !== 1
            || fakeState.writes.length !== 2
            || fakeState.writes[0].groupId !== "G3"
            || fakeState.writes[0].moduleId !== "omarchy.tray"
            || fakeState.writes[0].key !== "pinned"
            || fakeState.writes[0].value[0] !== "fixture-drawer"
            || fakeState.writes[1].key !== "hidden")
          return root.fail("embedded tray pin did not persist into G3: "
            + JSON.stringify(fakeState.writes))
        status.trayWidget.trayMenuOpen = true
        status.closeTrayDrawer()
        status.trayWidget.pinnedItems = []
        status.trayWidget.drawerItems = []
        root.phase++
        root.phaseTicks = 0
      } else if (root.phase === 2) {
        if (root.phaseTicks < 3) return
        if (status.trayDrawerLoaded)
          return root.fail("closed tray drawer remained loaded")
        if (status.trayWidget.trayMenuOpen)
          return root.fail("closed tray drawer left the host app menu open")
        if (status.implicitWidth >= root.initialWidth)
          return root.fail("hidden tray did not release width: initial="
            + root.initialWidth + ", current=" + status.implicitWidth
            + ", anyPresented=" + status.hasVisibleChild
            + ", rowWidth=" + status.contentWidth)
        if (!status.open() || !status.opened
            || !status.notificationPanelOpen)
          return root.fail("local notification panel did not open")
        root.phase++
        root.phaseTicks = 0
      } else if (root.phase === 3) {
        if (!status.notificationPanelLoaded || root.phaseTicks < 3) return
        const notificationPanel = status.notificationPanelItem
        if (!fakeNotifications.focusedApps.length) {
          ["", "  ", "bad\napp", null, {}].forEach(app => notificationPanel.openNotification("past", app))
          if (fakeNotifications.focusedApps.length) return root.fail("invalid Recent app dispatched")
          notificationPanel.openNotification("past", notificationPanel.notificationService.pastModel.get(0).app)
          if (fakeNotifications.focusedApps.join() !== "Fixture" || status.notificationPanelOpen || fakeNotifications.dismissPendingCount !== 0) return root.fail("Recent focus/close invoked a Live action")
          status.open(); root.phaseTicks = 0; return
        }
        if (!root.checkedViewport) {
          if (pendingNotifications.count === 3) {
            for (let i = 3; i < 10; ++i)
              pendingNotifications.append({ app: "Fixture", summary: "Row " + i, body: "Body" })
            root.phaseTicks = 0; return
          }
          const list = root.notificationList(notificationPanel)
          const row = list?.itemAt(1, list.height - 1)
          if (!row || row.y + row.height !== list.height || list.height >= list.contentHeight)
            return root.fail("notification viewport split a card")
          pendingNotifications.remove(3, 7)
          root.checkedViewport = true; root.phaseTicks = 0; return
        }
        if (notificationPanel.ownerWidget !== status
            || notificationPanel.notificationService
              !== status.notificationService
            || notificationPanel.anchorItem === null
            || notificationPanel.bar !== fakeBar
            || notificationPanel.pendingCount !== 3
            || !notificationPanel.notificationService.pastDismissAvailable
            || !notificationPanel.notificationService.pastClearAvailable
            || fakeBar.activePopout !== status)
          return root.fail("notification panel injection/popout ownership")
        if (!root.groupingPrepared) {
          status.updateWidget.open()
          if (!status.updateWidget.popupOpen || status.notificationPanelOpen
              || fakeBar.activePopout !== status.updateWidget)
            return root.fail("update child lost ownership replacing notifications")
          status.open()
          pendingNotifications.set(0, { appIcon: Qt.resolvedUrl("fixtures/app.svg").toString(),
            body: "<b>Hello</b> &amp; bye<br/>next<img src='https://invalid.test/pixel'>", urgency: 2,
            timestamp: new Date(2026, 8, 26, 10, 30).getTime() })
          root.groupingPrepared = true; root.phaseTicks = 0; return
        }
        const checks = {
          body: notificationPanel.sanitizedBody(pendingNotifications.get(0).body, "Fixture", "") === "Hello & bye\nnext",
          icons: typeof notificationPanel.safeIconSource === "function" && notificationPanel.safeIconSource(pendingNotifications.get(0).appIcon) !== ""
            && ["https://invalid.test/pixel", "data:image/png;base64,AA", "file://remote/icon", "/no-such-shibumi-icon"].every(v => notificationPanel.safeIconSource(v) === ""),
        }
        console.log("234_NOTIFICATION_GROUPING", JSON.stringify(checks))
        if (Object.values(checks).some(ok => !ok)) return root.fail("grouping/body/icon/metadata presentation")
        notificationPanel.setDnd(false)
        notificationPanel.clearActive()
        notificationPanel.dismiss("pending", 0)
        if (fakeNotifications.dndToggleCount !== 2
            || fakeNotifications.markAllSeenCount !== 1
            || fakeNotifications.dismissPendingCount !== 1)
          return root.fail("notification actions bypassed official service")
        pendingNotifications.setProperty(0, "originalId", 7); notificationPanel.openNotification("pending", String(notificationPanel.activeRows[0].liveToken || ""))
        if (fakeNotifications.dismissPendingCount !== 2) return root.fail("panel did not use exact Live dispatch")
        status.trayWidget.managePopupOpen = true
        status.close()
        root.phase++
        root.phaseTicks = 0
      } else if (root.phase === 4) {
        if (root.phaseTicks < 3) return
        if (status.opened || status.notificationPanelLoaded
            || fakeBar.activePopout !== null)
          return root.fail("nested close cleanup")
        root.statusSettings = ({ displayMode: "icon" })
        root.phase++
        root.phaseTicks = 0
      } else if (root.phase === 5) {
        if (root.phaseTicks < 3) return
        if (!status.iconMode || status.fullMode || status.textMode
            || status.presentedCount !== 1 || !status.hasVisibleChild)
          return root.fail("icon display mode")
        root.statusSettings = ({ displayMode: "text" })
        root.phase++
        root.phaseTicks = 0
      } else if (root.phase === 6) {
        if (root.phaseTicks < 3) return
        if (!status.textMode || status.fullMode || status.iconMode
            || status.textLabel.length === 0 || !status.hasVisibleChild)
          return root.fail("text display mode")
        root.statusSettings = ({ displayMode: "full" })
        root.phase++
        root.phaseTicks = 0
      } else if (root.phase === 7) {
        if (root.phaseTicks < 3) return
        if (!status.fullMode || status.iconMode || status.textMode
            || status.presentedCount < 2)
          return root.fail("full display mode restoration")
        const v1Tokens = ({})
        for (const key in fakeBar.visualTokens)
          v1Tokens[key] = fakeBar.visualTokens[key]
        v1Tokens.shellStyle = "shibumi"
        v1Tokens.v2Shell = false
        fakeBar.visualTokens = v1Tokens
        root.statusSettings = ({
          displayMode: "full",
          color: "color05",
          colorMode: "border",
          tone: "background",
          surfaceOpacity: 0.6
        })
        root.phase++
        root.phaseTicks = 0
      } else if (root.phase === 8) {
        if (root.phaseTicks < 3) return
        if (status.v2Mode || !status.v1CustomToneActive
            || !Qt.colorEqual(status.updateWidget.contentColor, fakeBar.background)
            || Math.abs(status.trayDrawerIconColor.r
              - fakeBar.background.r) > 0.001
            || Math.abs(status.trayDrawerIconColor.g
              - fakeBar.background.g) > 0.001
            || Math.abs(status.trayDrawerIconColor.b
              - fakeBar.background.b) > 0.001
            || Math.abs(status.trayDrawerIconColor.a - 0.7) > 0.003
            || !Qt.colorEqual(
              status.notificationBadgeColor, "#e85d74")
            || !Qt.colorEqual(
              status.notificationBadgeTextColor, "#cc8844")
            || !Qt.colorEqual(status.badgeContrastColor, "#cc8844"))
          return root.fail("V1 tray drawer content tone"
            + " v2=" + status.v2Mode
            + " custom=" + status.v1CustomToneActive
            + " icon=" + status.trayDrawerIconColor
            + " background=" + fakeBar.background)
        const link = {displayName: "Fixture Widget", widgetMetadata: {}, openPanel: () => actionRecorder.run(["drawer-row"])}
        fakeBar.moduleSlots = [{activeItem: {objectName: "other", shownTrayWidgets: []}},
          {activeItem: {objectName: "this", shownTrayWidgets: [link]}}]
        if (!status.trayPresented || !status.openTrayDrawer()) return root.fail("widget-only tray unavailable")
        const panel = status.trayDrawerItem, row = panel.barWidgetRows.itemAt(0)
        if (panel.drawerItems.length || panel.barWidgetRows.count !== 1 || !row
            || row.text !== "Fixture Widget" || row.width !== row.parent.width)
          return root.fail("widget row count/name/full width/output isolation")
        row.clicked()
        fakeBar.moduleSlots = []
        statusLoader.active = false
        root.phase++
        root.phaseTicks = 0
      } else {
        if (root.phaseTicks < 3) return
        if (JSON.stringify(actionRecorder.commands.slice(-1)) !== '[["drawer-row"]]') return root.fail("widget own panel action")
        if (root.clickTargets.length !== 0 || fakeBar.activePopout !== null)
          return root.fail("destruction cleanup")
        if (!root.recordingChecked) return
        if (!root.dictationChecked) return
        stop()
        console.log("status plugin smoke passed")
        Qt.quit()
      }
    }
  }
}
