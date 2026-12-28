import QtQuick
import Quickshell
import Quickshell.Io
import "status" as Status

ShellRoot {
  id: root

  property bool finished: false
  function finish(code) {
    if (finished) return
    finished = true
    poller.stop()
    Qt.exit(code)
  }

  property int ticks: 0
  readonly property int expectedHistoryCount: Number(
    Quickshell.env("SHIBUMI_EXPECTED_HISTORY_COUNT") || 0)
  readonly property string historyRace:
    Quickshell.env("SHIBUMI_HISTORY_RACE")
  readonly property string historyMutation:
    Quickshell.env("SHIBUMI_HISTORY_MUTATION")
  property int mutationPhase: 0
  property int mutationStartTick: 0
  readonly property bool proxyCase: Quickshell.env("SHIBUMI_HISTORY_MODE") === "proxy"
  readonly property bool jsonCase: Quickshell.env("SHIBUMI_HISTORY_MODE").startsWith("json")
  property int proxyPhase: 0
  property var proxyChecks: ({})
  property var reloadedAdapter: null
  Component { id: reloadFactory; Status.NotificationAdapter {} }

  function clickLive(token) { return typeof adapter.invokeLive === "function" ? adapter.invokeLive(token) : adapter.focusApp(adapter.pendingModel.get(0)) }
  function fail(message) {
    if (finished) return
    console.error("notification-adapter-smoke:", message)
    finish(1)
  }

  ListModel {
    id: liveRows
    ListElement {
      originalId: 7
      app: "Live fixture"
      appIcon: ""
      summary: "Current notification"
      body: "Primitive host row"
      image: ""
      glyph: ""
      exec: ""
      urgency: 1
      expireTimeout: 8000
      timestamp: 100
    }
  }

  ListModel {
    id: legacyPastRows
    ListElement {
      originalId: 18
      app: "Legacy fixture"
      appIcon: ""
      summary: "Legacy recent"
      body: "Legacy history row"
      image: ""
      urgency: 1
      expireTimeout: 0
      timestamp: 201
    }
  }

  QtObject {
    id: currentHost
    property var popupModel: liveRows
    property bool doNotDisturb: false
    property int dismissCount: 0
    property int clearCount: 0
    property string focusedSummary: ""
    property string clickResult: ""
    function invokePopupDefault(index) { if (clickResult === "error") throw Error("fixture action"); clickResult = popupModel.get(index).summary; focusApp(popupModel.get(index)) }
    function setDoNotDisturb(value) { doNotDisturb = value === true }
    function dismissPopup(index) {
      if (index < 0 || index >= popupModel.count) return
      dismissCount++
      popupModel.remove(index)
    }
    function clearPopups() { clearCount++; popupModel.clear() }
    function focusApp(entry) {
      focusedSummary = String(entry && entry.summary || "")
    }
  }

  // The real notification proxy exposes only DND, not models or focus actions.
  QtObject {
    id: dndOnlyHost
    property bool doNotDisturb: true
    function setDoNotDisturb(value) { doNotDisturb = value === true }
  }

  QtObject {
    id: legacyHost
    property var popupModel: liveRows
    property var pendingModel: liveRows
    property var pastModel: legacyPastRows
  }

  QtObject {
    id: currentShell
    function firstPartyServiceFor(_id) { return currentHost }
  }
  QtObject {
    id: dndOnlyShell
    function firstPartyServiceFor(_id) { return dndOnlyHost }
  }
  QtObject {
    id: legacyShell
    function firstPartyServiceFor(_id) { return legacyHost }
  }

  QtObject { id: modern; property var historyEntries: []; function firstPartyServiceFor(id) { return modern } }
  Status.NotificationAdapter { id: adapter }
  Status.NotificationAdapter { id: dndOnlyAdapter }
  Status.NotificationAdapter { id: legacyAdapter }
  Status.NotificationAdapter { id: unavailableAdapter }
  Status.NotificationStatusView { id: counts; bar: null; notificationService: dndOnlyAdapter }
  Process { id: externalClear; command: ["sh", "-c", "rm -f \"$1\"/*.json", "--", dndOnlyAdapter.historyDir] }
  Process { id: jsonReplace; command: ["mv", "--", dndOnlyAdapter.historyDir + ".next", dndOnlyAdapter.historyDir + ".json"] }
  FileView { id: proxyHistory; path: dndOnlyAdapter.historyDir + "/proxy.json"; preload: false; printErrors: false }
  FileView { id: proxyReceipt; path: Quickshell.env("SHIBUMI_FOCUS_ARGV"); preload: false; printErrors: false }
  FileView { id: hiddenKeys; path: Quickshell.env("HOME") + "/.local/state/shibumi/notifications/hidden.json"; preload: false; printErrors: false }

  Component.onCompleted: {
    dndOnlyAdapter.attachShell(dndOnlyShell)
    if (!jsonCase) {
      adapter.attachShell(currentShell)
      legacyAdapter.attachShell(legacyShell)
    }
    unavailableAdapter.attachShell(null)
    if (dndOnlyAdapter.historyState !== "loading" || counts.tooltipText !== "Recent: Loading · DND")
      root.fail("initial history state is not loading without hover/open")
  }

  Timer {
    id: poller
    interval: 20
    repeat: true
    running: true
    onTriggered: {
      if (root.finished) return
      root.ticks++
      if (Quickshell.env("SHIBUMI_HISTORY_MODE") === "mixed" && root.proxyPhase < 2) {
        if (dndOnlyAdapter.historyState === "loading") return
        if (!root.proxyPhase && (dndOnlyAdapter.historyLayout !== "directory" || dndOnlyAdapter.recentCount !== 10)) return root.fail("stale JSON hid directory")
        if (root.proxyPhase && (dndOnlyAdapter.historyLayout !== "json" || dndOnlyAdapter.recentCount || dndOnlyAdapter.historyState !== "ready")) return root.fail("modern host ignored hidden JSON")
        dndOnlyAdapter.attachShell(root.proxyPhase++ ? dndOnlyShell : modern)
        root.ticks = 0
        return
      }
      if (root.jsonCase) {
        if (root.ticks > 100) return root.fail("JSON history deadline")
        if (dndOnlyAdapter.historyState === "loading") return
        if (dndOnlyAdapter.historyLayout !== "json" || dndOnlyAdapter.liveAvailable
            || dndOnlyAdapter.pendingCount || !dndOnlyAdapter.pastDismissAvailable
            || !dndOnlyAdapter.pastClearAvailable
            || dndOnlyAdapter.startHistoryMutation(["touch", Quickshell.env("SHIBUMI_FOCUS_ARGV") + ".mutation"]))
          return root.fail("JSON history exposed mutation or Live access")
        if (Quickshell.env("SHIBUMI_HISTORY_MODE") !== "json") {
          if (dndOnlyAdapter.historyState !== "unavailable" || dndOnlyAdapter.recentCount
              || counts.tooltipText !== "Recent: Unavailable · DND")
            return root.fail("invalid JSON history fell back to directory")
        } else if (root.proxyPhase === 0) {
          const first = dndOnlyAdapter.pastModel.get(0)
          if (dndOnlyAdapter.historyState !== "ready" || dndOnlyAdapter.recentCount !== 10
              || first.summary !== "History 12" || first.timestamp !== 88000
              || first.fileName || first.image || first.exec || first.execArgv
              || dndOnlyAdapter.pastModel.get(9).summary !== "History 3"
              || counts.tooltipText !== "10 Recent · DND")
            return root.fail("keyed JSON order/seconds/limit/tooltip")
          if (!dndOnlyAdapter.focusApp(first, true)) return root.fail("JSON focus-only refused")
          if (!dndOnlyAdapter.dismissPast(0) || dndOnlyAdapter.recentCount !== 9
              || !dndOnlyAdapter.clearPast() || dndOnlyAdapter.recentCount !== 0)
            return root.fail("JSON local dismiss/clear")
          root.reloadedAdapter = reloadFactory.createObject(root)
          root.reloadedAdapter.attachShell(dndOnlyShell)
          root.proxyPhase = 1
          return
        } else if (root.proxyPhase === 1) {
          if (root.reloadedAdapter.historyState !== "ready") return
          if (root.reloadedAdapter.recentCount !== 0)
            return root.fail("Clear all did not persist hides for the entire host history")
          jsonReplace.running = true
          root.proxyPhase = 2
          return
        } else {
          // Require the host rewrite to prune hides, not merely an already-empty view.
          hiddenKeys.reload()
          if (hiddenKeys.text() !== '["n12"]') return
          if (root.reloadedAdapter.recentCount !== 0) return
          if (dndOnlyAdapter.recentCount !== 0
              || counts.tooltipText !== "0 Recent · DND") return root.fail("atomic JSON refresh")
          proxyReceipt.reload()
          if (!proxyReceipt.text().length) return
        }
        if (!dndOnlyAdapter.setDoNotDisturb(false) || dndOnlyAdapter.doNotDisturb)
          return root.fail("JSON proxy DND")
        console.log("notification JSON history passed")
        root.finish(0)
        return
      }
      if (root.proxyCase) {
        if (root.ticks > 100) return root.fail("proxy badge/focus deadline")
        if (dndOnlyAdapter.historyState !== "ready") return
        const badge = Array.from(counts.children).find(child => child.z === counts.badgeLayer)
        if (!badge) return root.fail("proxy badge missing")
        if (root.proxyPhase === 0) {
          root.proxyChecks.emptyReady = !dndOnlyAdapter.liveAvailable && counts.countsKnown
            && !badge.visible && badge.children[0].text !== "?"
            && counts.tooltipText === "0 Recent · DND"
          proxyHistory.setText(JSON.stringify({app: Quickshell.env("SHIBUMI_PROXY_APP"), summary: "Proxy recent", timestamp: 1}))
          root.proxyPhase = 1
          return
        }
        if (root.proxyPhase === 1) {
          if (dndOnlyAdapter.recentCount !== 1) return
          root.proxyChecks.one = badge.visible && counts.notificationCount === 1 && badge.children[0].text === "1"
            && counts.tooltipText === "1 Recent · DND"
          root.proxyChecks.emptyApp = !dndOnlyAdapter.focusApp({app: ""}, true)
          root.proxyChecks.focus = dndOnlyAdapter.focusApp(dndOnlyAdapter.pastModel.get(0), true)
          console.log("259_PROXY", JSON.stringify(root.proxyChecks))
          if (Object.values(root.proxyChecks).some(ok => !ok)) return root.fail("proxy badge/focus")
          root.proxyPhase = 2
        }
        proxyReceipt.reload()
        if (!proxyReceipt.text().length) return
        console.log("notification proxy badge/focus passed")
        root.finish(0)
        return
      }
      if (root.ticks === 2) {
        if (!adapter.available || !adapter.liveAvailable
            || !adapter.historyAvailable || adapter.pendingCount !== 1
            || !dndOnlyAdapter.available || dndOnlyAdapter.liveAvailable
            || !dndOnlyAdapter.historyAvailable
            || dndOnlyAdapter.pendingCount !== 0
            || legacyAdapter.pastModel.count !== 1
            || unavailableAdapter.available
            || unavailableAdapter.historyAvailable)
          return root.fail("capabilities do not match the host models")
        if (root.historyRace && !dndOnlyAdapter.showHistory())
          return root.fail("Recent did not start the private history read")
        if (root.historyRace === "refresh") {
          dndOnlyAdapter.attachShell(currentShell)
          if (!dndOnlyAdapter.showHistory())
            return root.fail("replacement host refresh was not accepted")
        } else if (root.historyRace === "same-refresh") {
          if (!dndOnlyAdapter.showHistory())
            return root.fail("same-host refresh was not accepted")
          dndOnlyAdapter.attachShell(dndOnlyShell)
        } else {
          if (root.historyRace && !adapter.showHistory())
            return root.fail("live-host history read was not accepted")
          if (root.historyRace === "detach") {
            dndOnlyAdapter.attachShell(null)
            if (dndOnlyAdapter.available || dndOnlyAdapter.recentCount !== 0)
              return root.fail("detach did not clean up history immediately")
          } else if (root.historyRace === "replace") {
            dndOnlyAdapter.attachShell(legacyShell)
          }
        }
      }
      if (root.ticks < (root.historyRace ? 40 : 2)) return
      if (!root.historyRace && (adapter.historyState === "loading"
          || dndOnlyAdapter.historyState === "loading")) return
      if (!root.historyRace && !root.mutationPhase
          && (adapter.historyState !== (Quickshell.env("SHIBUMI_HISTORY_MODE") === "missing" ? "unavailable" : "ready")
            || counts.tooltipText !== (adapter.historyState === "ready"
              ? root.expectedHistoryCount + " Recent" : "Recent: Unavailable") + " · DND"))
        return root.fail("eager snapshot/tooltip state without hover/open")
      if (root.historyRace && root.historyRace !== "mutation-replace") {
        const refresh = root.historyRace === "refresh"
          || root.historyRace === "same-refresh"
        const expected = root.historyRace === "replace" || refresh ? 1 : 0
        const summary = refresh ? "New host history" : "Legacy recent"
        if (adapter.recentCount !== (refresh ? 1 : root.expectedHistoryCount)
            || dndOnlyAdapter.recentCount !== expected
            || (expected && dndOnlyAdapter.pastModel.get(0).summary
              !== summary)
            || (root.historyRace === "detach" && dndOnlyAdapter.available))
          return root.fail("stale history crossed " + root.historyRace)
        console.log("notification history " + root.historyRace
          + " race passed")
        root.finish(0)
        return
      }
      if (root.mutationPhase === 1) {
        if (dndOnlyAdapter.pastModel.count !== root.expectedHistoryCount
            || dndOnlyAdapter.pastModel.get(0).summary !== "History 11") return
        console.log("notification history dismiss passed")
        root.finish(0)
        return
      }
      if (root.mutationPhase === 2) {
        if (dndOnlyAdapter.recentCount !== 0 || dndOnlyAdapter.historyState !== "ready") return
        if (dndOnlyAdapter.historyLayout !== "directory") return root.fail("empty directory lost authority")
        console.log("notification history clear passed")
        root.finish(0)
        return
      }
      if (root.mutationPhase === 3) {
        if (root.ticks < root.mutationStartTick + 20) return
        if (dndOnlyAdapter.recentCount !== root.expectedHistoryCount
            || dndOnlyAdapter.pastModel.get(0).summary !== "History 11"
            || dndOnlyAdapter.pendingCount !== 1)
          return root.fail("stale mutation callback crossed host replacement")
        console.log("notification history mutation replace race passed")
        root.finish(0)
        return
      }
      if (dndOnlyAdapter.pastModel.count !== root.expectedHistoryCount
          || adapter.pastModel.count !== root.expectedHistoryCount)
        return root.fail("history read did not produce the expected rows")
      if (root.expectedHistoryCount > 0
          && (dndOnlyAdapter.pastModel.get(0).summary !== "History 12"
            || dndOnlyAdapter.pastModel.get(9).summary !== "History 3"))
        return root.fail("history rows were not sorted and limited to ten")
      if (adapter.pendingCount !== 1
          || adapter.pendingModel.get(0).summary !== "Current notification")
        return root.fail("history read mutated the live popup model")
      if (root.historyMutation === "external-clear") {
        externalClear.running = true
        root.mutationPhase = 2
        return
      }
      if (!dndOnlyAdapter.setDoNotDisturb(false)
          || dndOnlyAdapter.doNotDisturb)
        return root.fail("DND-only proxy action failed")
      if (!dndOnlyAdapter.pastDismissAvailable
          || !dndOnlyAdapter.pastClearAvailable)
        return root.fail("file-backed history did not expose mutation actions")
      for (const invalidName of ["../escape.json", "/tmp/escape.json",
          "control\n.json", "back\\slash.json", "not-json"]) {
        const invalidIndex = dndOnlyAdapter.pastModel.count
        dndOnlyAdapter.pastModel.append({
          fileName: invalidName, summary: "Invalid history path",
          timestamp: 999
        })
        if (dndOnlyAdapter.dismissPast(invalidIndex))
          return root.fail("malformed history filename reached the mutation")
        dndOnlyAdapter.pastModel.remove(invalidIndex)
      }
      if (root.historyMutation === "dismiss") {
        if (!dndOnlyAdapter.dismissPast(0))
          return root.fail("history dismiss was refused")
        root.mutationStartTick = root.ticks
        root.mutationPhase = root.historyRace === "mutation-replace" ? 3 : 1
        if (root.mutationPhase === 3) dndOnlyAdapter.attachShell(currentShell)
        return
      }
      if (root.historyMutation === "clear") {
        if (!dndOnlyAdapter.clearPast())
          return root.fail("history clear was refused")
        root.mutationPhase = 2
        return
      }
      counts.notificationService = adapter
      adapter.setDoNotDisturb(true)
      if (counts.tooltipText !== "1 Live · " + (adapter.historyState === "ready" ? root.expectedHistoryCount + " Recent" : "Recent: Unavailable") + " · DND")
        return root.fail("live/recent tooltip with DND")
      liveRows.append({
        id: 8, originalId: 8, app: "Live fixture", appIcon: "",
        summary: "Second notification", body: "Reactive row", image: "",
        glyph: "", exec: "", urgency: 1, expireTimeout: 8000,
        timestamp: 101
      })
      const token = String(adapter.pendingModel.get(0).liveToken || ""), checks = {}
      checks.defaultPath = clickLive(token) && currentHost.clickResult === "Current notification"
      liveRows.move(0, 1, 1); checks.reorder = !clickLive(token) && clickLive(String(adapter.pendingModel.get(1).liveToken || "")) && currentHost.clickResult === "Current notification"
      const reordered = String(adapter.pendingModel.get(1).liveToken || ""), replacement = adapter.primitiveEntry(liveRows.get(1)); liveRows.remove(1); liveRows.insert(1, replacement)
      checks.replacement = !clickLive(reordered) && JSON.stringify(adapter.primitiveEntry(liveRows.get(1))) === JSON.stringify(replacement)
      const latest = String(adapter.pendingModel.get(1).liveToken || ""); currentHost.clickResult = "error"; currentHost.focusedSummary = ""
      checks.error = !clickLive(latest) && currentHost.focusedSummary === ""; currentHost.clickResult = ""
      checks.fallback = clickLive(latest) && currentHost.focusedSummary === "Current notification"
      adapter.attachShell(null); adapter.attachShell(currentShell); checks.generation = !clickLive(latest)
      const dying = String(adapter.pendingModel.get(0).liveToken || ""), removed = adapter.primitiveEntry(liveRows.get(0)); liveRows.remove(0)
      checks.expiry = !clickLive(dying); checks.missing = !clickLive("missing"); liveRows.append(removed)
      console.log("235_LIVE_CLICK", JSON.stringify(checks)); if (Object.values(checks).some(ok => !ok)) return root.fail("live click identity/default/error")
      if (adapter.pendingCount !== 2
          || !adapter.focusApp(adapter.pendingModel.get(0))
          || currentHost.focusedSummary !== "Current notification"
          || !adapter.dismissPending(0) || currentHost.dismissCount !== 1
          || adapter.pendingCount !== 1
          || !adapter.clearPending() || currentHost.clearCount !== 1
          || adapter.pendingCount !== 0)
        return root.fail("live model or actions did not remain reactive")
      adapter.attachShell(null)
      if (adapter.available || adapter.pendingCount !== 0
          || adapter.recentCount !== 0)
        return root.fail("host replacement did not clear primitive rows")
      console.log("notification adapter smoke passed")
      root.finish(0)
    }
  }
}
