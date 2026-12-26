pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import "ai" as Ai
import qs.Commons as Commons

ShellRoot {
  id: root

  property int phase: 0
  property int ticks: 0
  property real stableProviderWidth: 0
  property var clickTargets: []
  property bool waitingBackendTransition: false
  property bool waitingExpiryProbe: false
  property var expiryProbeRecord: null
  property int codexStatusProbeStage: 0
  property var codexStatusOriginalRecord: null
  property string codexStatusOriginalTool: ""
  property bool codexStatusProbePassed: false
  property bool midnightRacePassed: false
  property int midnightRaceStage: 0
  property int midnightRaceTicks: 0
  property var iconMatrix: [
    { providerId: "claude", v2Shell: false, customFill: false, baseOpacity: 0.25 },
    { providerId: "codex", v2Shell: false, customFill: false, baseOpacity: 0.65 },
    { providerId: "opencode", v2Shell: false, customFill: false, baseOpacity: 0.5 },
    { providerId: "claude", v2Shell: false, customFill: true, baseOpacity: 0.65 },
    { providerId: "codex", v2Shell: false, customFill: true, baseOpacity: 0.65 },
    { providerId: "opencode", v2Shell: false, customFill: true, baseOpacity: 0.65 },
    { providerId: "claude", v2Shell: true, customFill: false, baseOpacity: 0.25 },
    { providerId: "codex", v2Shell: true, customFill: false, baseOpacity: 0.65 },
    { providerId: "opencode", v2Shell: true, customFill: false, baseOpacity: 0.5 },
    { providerId: "claude", v2Shell: true, customFill: true, baseOpacity: 0.65 },
    { providerId: "codex", v2Shell: true, customFill: true, baseOpacity: 0.65 },
    { providerId: "opencode", v2Shell: true, customFill: true, baseOpacity: 0.65 }
  ]

  function fail(message) {
    console.error("ai-plugin-smoke:", message)
    Qt.exit(1)
  }

  function compactTooltipContract() {
    const scoped = {backend:"omarchy.agents", limits:[{label:"Claude/GPT Session",percent:0.99},{label:"Session",percent:0.2},{label:"Weekly",percent:0.4}]}
    if (agentsService.bindingWindow(scoped).title !== "Weekly" || agentsService.usagePercent(scoped) !== 40) return false
    if (JSON.stringify(firstLoader.item.lightReadings(scoped)) !== '{"session":0.2,"week":0.4}') return false
    scoped.limits = [{label:"Claude/GPT Monthly",percent:0.9},{label:"Session",percent:0.2}]
    if (agentsService.bindingWindow(scoped).title !== "Claude/GPT Monthly") return false
    scoped.limits = [{label:"Claude/GPT Weekly",percent:0.4},{label:"Session",percent:0.4}]
    if (agentsService.bindingWindow(scoped).title !== "Session" || agentsService.bindingWindow({limits:[]}) !== null) return false
    claudeProvider.rateLimitResetAt = "2000-01-01T00:00:00Z"
    const checks = { selectedReset: aiService.tooltipText() === "Claude Code · live\nSession: 3% · resets in now" }
    claudeProvider.rateLimitResetAt = ""; claudeProvider.secondaryRateLimitLabel = ""
    checks.clock = emptyAgentsPanel.clockRunning === false; emptyPanelOwner.opened = true
    checks.clock = checks.clock && emptyAgentsPanel.clockRunning === true; emptyPanelOwner.opened = false
    checks.clock = checks.clock && emptyAgentsPanel.clockRunning === false
    console.log("AI_PRESENTATION_CASES", JSON.stringify(checks))
    const layout = { noBalance: emptyAgentsPanel.balanceVisible === false }
    console.log("243_AI_LAYOUT", JSON.stringify(layout))
    return Object.values(checks).every(value => value) && Object.values(layout).every(value => value)
  }

  function descendants(item) {
    return Array.from(item.children || []).reduce((items, child) => items.concat([child], descendants(child)), [])
  }

  function compactDailyTokenLabels() {
    const record = JSON.parse(codexStatusRecord(true, true))
    record.id = "claude"; record.name = "Claude Code"
    emptyAgentsPanel.aiService = agentsService
    emptyAgentsPanel.contentWidth = 320
    emptyAgentsPanel.nowMs = Date.now()
    const values = [1054540000, 1002400000, 1295660000, 1765390000,
      2054540000, 3002400000, 4007230000]
    record.recentDays = values.map((value, i) => ({
      date: emptyAgentsPanel.dayKey(i - 6), messageCount: value }))
    agentsService.applyAgentRecord("claude", JSON.stringify(record))
    agentsService.selectTool("claude")
    Qt.callLater(function() {
      const columns = root.descendants(emptyAgentsPanel).filter(item =>
        item.modelData && typeof item.modelData.messageCount === "number"
        && item.modelData.date && item.children.length === 2)
      const labels = columns.map(column => ({ value: column.modelData.messageCount,
        text: column.children[0].text, implicitWidth: column.children[0].implicitWidth,
        columnWidth: column.width }))
      const example = agentsService.formatTokens(1054540000)
      console.log("AI_DAILY_TOKEN_LABELS", JSON.stringify({example: example, labels: labels}))
      if (example !== "1.1B" || labels.length !== 7 || !labels.every(label =>
          label.value >= 1e9 && label.columnWidth > 0
          && label.implicitWidth <= label.columnWidth))
        return root.fail("daily token labels exceed their columns or compact format drifted")
      otherAccountsContract()
    })
  }

  function otherAccountsContract() {
    // Legacy hosts retain the read-only rows regardless of the runner's PATH.
    agentsService.accountChecked = true
    agentsService.accountCommands = false
    const saved = agentsService.agentRecords.claude, raw = JSON.parse(codexStatusRecord(true, true))
    raw.id = "claude"; raw.name = "Claude Code"; raw.tierLabel = "Team"
    const windows = values => values.map((percent, i) => ({label: i ? "Weekly" : "Session (5-hour)", percent: percent, resetsAt: ""}))
    raw.limits = windows([0.23, 0.61])
    const active = {id: "work", active: true, label: "Work", plan: "Team", limits: raw.limits}
    const other = {active: false, label: "Personal", plan: "Pro", limits: windows([0, 0.92]), email: "private@example.test", id: "secret-id", usageStatusText: "secret-status"}
    let stage = 0, baseline = ""
    function next() {
      raw.accounts = [undefined, [active], [active, other], [active, Object.assign({}, other, {stale: true, limits: windows([0, 0.92, 0.5])}), {active: false, label: "Empty", plan: "Pro", limits: []}]][stage]
      agentsService.applyAgentRecord("claude", JSON.stringify(raw))
      Qt.callLater(function() { Qt.callLater(function() {
        const p = agentsService.providerFor("claude"), nodes = root.descendants(emptyAgentsPanel)
        nodes.slice().reverse().forEach(n => { if (typeof n.forceLayout === "function") n.forceLayout() })
        const names = nodes.filter(n => n.modelData && "stale" in n.modelData && "plan" in n.modelData)
        const rows = nodes.filter(n => "usageColor" in n), compact = rows.filter(n => n.width < emptyAgentsPanel.contentWidth * 0.75)
        const texts = nodes.filter(n => "text" in n).map(n => String(n.text))
        const geometry = JSON.stringify(rows.slice(0, 2).map(n => [n.width, n.height, n.mapToItem(emptyAgentsPanel, 0, 0).y]))
        if (!stage) baseline = geometry
        console.log("464_ACCOUNTS", JSON.stringify({stage: stage, accounts: p.accounts.length, names: names.length, rows: rows.length, compact: compact.length, geometry: geometry}))
        if (stage >= 2 && (p.accounts[0].id !== "work" || !p.accounts[0].active
            || p.accounts[1].id !== "secret-id" || p.accounts[1].active)) return root.fail("missing account targets")
        if (geometry !== baseline || names.length !== (stage < 2 ? 0 : stage - 1) || rows.length !== [2, 2, 4, 5][stage]
            || texts.some(t => /private@|secret-id|secret-status/.test(t)) || p.tierLabel !== "Team"
            || agentsService.limitWindows(p).map(w => w.percent).join() !== "23,61"
            || (stage >= 2 && (compact[0].value !== 0 || compact[1].value !== 92 || compact[0].y !== compact[1].y))
            || (stage === 2 && !Qt.colorEqual(compact[1].usageColor, Commons.Color.urgent))
            || (stage === 3 && (!compact.every(n => n.dimmed) || compact[2].y <= compact[0].y || !texts.includes("Unavailable"))))
          return root.fail("other accounts privacy/order/rows/active geometry")
        if (++stage < 4) return next()
        raw.accounts = Array.from({length: 20}, () => Object.assign({}, other, {label: "x".repeat(600), plan: "y".repeat(600), limits: windows(Array(16).fill(0))}))
        agentsService.applyAgentRecord("claude", JSON.stringify(raw))
        const bounded = agentsService.providerFor("claude").accounts
        if (bounded.length !== 20 || !bounded.every(a => a.label.length === 512 && a.plan.length === 512 && a.limits.length === 6 && !a.email && !a.usageStatusText)) return root.fail("account bounds")
        raw.accounts = [Object.assign({}, other, {limits: windows([2])}), Object.assign({}, other, {limits: windows(Array(17).fill(0))}), null]
        agentsService.applyAgentRecord("claude", JSON.stringify(raw))
        if (agentsService.providerFor("claude").accounts.length) return root.fail("invalid account limits")
        raw.accounts = [active, other]
        agentsService.applyAgentRecord("claude", JSON.stringify(raw))
        agentsService.accountCommands = {use: "/usr/bin/true", terminal: "/usr/bin/true", add: "fixture"}
        emptyPanelOwner.opened = true
        const footer = root.descendants(emptyAgentsPanel).find(n => n.Accessible.name === "Accounts" && n.activeFocusOnTab)
        if (!footer || !emptyAgentsPanel.renderedModelCount) return root.fail("missing models or Accounts")
        footer.parent.forceLayout()
        if (Array.from(footer.parent.children).some(n => n.visible && n.height === 1 && n.y < footer.y && footer.y - n.y <= 12))
          return root.fail("duplicate line after models")
        emptyAgentsPanel.focusTarget.textKey("a", Qt.NoModifier)
        const page = root.descendants(emptyAgentsPanel).find(n => typeof n.act === "function")
        if (!page) return root.fail("Accounts shortcut")
        agentsService.waitingForRecordChanged.connect(function returned() {
          agentsService.waitingForRecordChanged.disconnect(returned)
          Qt.callLater(function() {
            agentsService.applyAgentRecord("claude", JSON.stringify(raw))
            if (!agentsService.accountBusy) return root.fail("old record released account guard")
            other.active = true; active.active = false
            agentsService.applyAgentRecord("claude", JSON.stringify(raw))
            if (agentsService.accountBusy) return root.fail("new active account did not settle")
            page.act("add", "Fixture")
            if (emptyPanelOwner.opened || agentsService.accountBusy) return root.fail("sign-in retained panel or busy state")
            agentsService.accountCommands = false
            agentsService.agentRecords.claude = saved; agentsService.providerRevision++; genericProbe.start()
          })
        })
        page.act("use", other.id)
      }) })
    }
    next()
  }

  QtObject { id: cacheShell; property var state: null; property var bar: fakeBar; function serviceFor(_id) { return state } }
  Component { id: cacheProbe; Ai.Service {
    property var calls: []
    function startBackendProcess(_kind, command) { calls = calls.concat([command]); return true }
  } }
  function checkCachedDiscovery() {
    const timer = (s, ms) => Array.from(s.resources).find(o => "interval" in o && o.interval === ms)
    for (const hours of [1, 7, 0, 6, 25, -1, 2, 3]) {
      cacheShell.state = null
      const p = cacheProbe.createObject(startupEmpty, {shell: cacheShell, omarchyPath: startupEmpty.omarchyPath, agentsUsageDirOverride: startupEmpty.agentsUsageDir})
      p.providerOverrides = ["claude", "codex", "grok", "hermes", "opencode"].map(id => ({providerId: id, ready: true}))
      const before = p.providerEnablementSignature, now = Date.now(), at = now - hours * 3600000
      if (hours !== 0) p.applyAgentRecord("unused", JSON.stringify({schemaVersion: hours === 3 ? 2 : 1, id: "unused", name: "Unused", ready: false, limits: [], updatedAt: new Date(at).toISOString()}), now)
      cacheShell.state = agentsState; void(p.serviceActive); void(p.providers); timer(p, 10000).triggered()
      if (hours === 2) { fakeBar.agentsDisabled = true; fakeBar.agentsDisabled = false }
      timer(p, 120000).triggered()
      if (before === p.providerEnablementSignature || p.calls[0].slice(2).join(" ") !== "--except opencode --except fireworks claude codex grok hermes"
          || p.calls.length !== (hours === 1 ? 1 : 2) || (hours === 1 && p.lastDiscoveryStartedAtMs !== at)) { p.destroy(); return false }
      console.log("442_AI_CACHE", JSON.stringify({hours: hours, commands: p.calls, nextDueAfterStartMs: (hours === 1 ? -3600000 : 120000) + p.agentsDiscoveryInterval}))
      p.lastDiscoveryStartedAtMs = Date.now() - p.agentsDiscoveryInterval + 1000; p.requestPeriodicBackend(); if (p.runningBackendDiscovery) { p.destroy(); return false }
      p.lastDiscoveryStartedAtMs = Date.now() - p.agentsDiscoveryInterval; p.requestPeriodicBackend(); if (!p.runningBackendDiscovery) { p.destroy(); return false }
      const savedService = emptyAgentsPanel.aiService, discoveryAt = p.lastDiscoveryStartedAtMs, flags = () => JSON.stringify([p.pendingBackendRefresh, p.pendingBackendForce, p.pendingBackendDiscovery, p.startupRefreshPending, p.startupDiscoveryPending]), beforeFlags = flags()
      p.runningBackendDiscovery = false; p.providerOverrides = ["claude", "codex"].map(id => ({providerId: id, ready: true})); p.calls = []; emptyAgentsPanel.aiService = p
      const openingDiscoveryFlag = p.runningBackendDiscovery; emptyPanelOwner.opened = true; void(emptyAgentsPanel.open); emptyPanelOwner.opened = false; void(emptyAgentsPanel.open)
      const openRuns = p.calls.length, command = p.calls[0]; p.backendProcessKind = "agents-update"; p.panelOpened()
      const activeRuns = p.calls.length - openRuns, activeQueued = p.pendingBackendRefresh; p.finishBackendProcess(1); const failedRuns = p.calls.length - openRuns, failedQueued = p.pendingBackendRefresh || p.pendingBackendDiscovery; p.pendingBackendRefresh = true; p.panelOpened()
      const pendingRuns = p.calls.length - openRuns; p.pendingBackendRefresh = false; p.providerOverrides = [{providerId: "opencode", ready: true}]; p.panelOpened()
      const emptyRuns = p.calls.length - openRuns; emptyAgentsPanel.aiService = savedService
      const unchanged = p.lastDiscoveryStartedAtMs === discoveryAt && flags() === beforeFlags && !openingDiscoveryFlag && p.runningBackendDiscovery
      console.log("457_AI_OPEN", JSON.stringify({hours: hours, openRuns: openRuns, command: command, activeRuns: activeRuns, activeQueued: activeQueued, pendingRuns: pendingRuns, emptyRuns: emptyRuns, openingDiscoveryFlag: openingDiscoveryFlag, failedRuns: failedRuns, failedQueued: failedQueued, discoveryBefore: discoveryAt, discoveryAfter: p.lastDiscoveryStartedAtMs, flagsUnchanged: flags() === beforeFlags}))
      if (openRuns !== 1 || activeRuns || activeQueued || pendingRuns || emptyRuns || failedRuns || failedQueued || !unchanged || command.slice(2).join(" ") !== "--limits-only --except opencode --except fireworks claude codex") { p.destroy(); return false }
      p.destroy()
    }
    return true
  }
  property bool startupChecked: false
  Ai.Service { id: startupEmpty; shell: agentsShell
    omarchyPath: Quickshell.env("SHIBUMI_TEST_OMARCHY_PATH")
    agentsUsageDirOverride: omarchyPath + "/bin"
  }
  function checkStartup() {
    const s = agentsService
    const widget = firstLoader.item
    if (aiService.presentationWidgets.length !== 2) return fail("AI placement registration")
    widget.aiServiceOverride = agentsService
    if (aiService.presentationWidgets.length !== 1 || agentsService.presentationWidgets.indexOf(widget) < 0)
      return fail("AI service replacement registration")
    widget.aiServiceOverride = null
    secondLoader.active = false
    if (aiService.presentationWidgets.length !== 1) return fail("AI placement destruction")
    secondLoader.active = true
    if (aiService.presentationWidgets.length !== 2) return fail("AI placement restoration")
    for (const action of ["summon", "toggle", "toggle", "hide"]) {
      if (!aiService.routePanel(action) || widget.opened !== (action === "summon" || action === "toggle" && fakeBar.routeCalls === 3))
        return fail("agents compatibility panel routing")
    }
    if (!aiService.setProviderShown("claude", false) || fakeState.providerPatch.claude.enabled !== false
        || !aiService.setProviderShown("claude", true) || fakeState.providerPatch.claude.enabled !== true
        || aiService.setProviderShown("../claude", true)) return fail("agents provider visibility mapping")
    if (s.providers.length !== 2) return false
    if (!checkCachedDiscovery()) { fail("cached discovery/startup enablement/periodic boundary"); return false }
    const timer = (service, ms) => Array.from(service.resources).find(o => "interval" in o && o.interval === ms)
    const first = timer(s, 10000), discovery = timer(s, 120000)
    if (!first.running || !discovery.running || first.repeat || discovery.repeat || s.backendProcessKind !== "") { fail("startup clocks/early dispatch"); return false }
    s.reconcileBackendLifecycle(false)
    if (s.backendProcessKind !== "") { fail("pre-start reconcile dispatched"); return false }
    first.triggered()
    if (s.backendProcessKind !== "agents-update" || s.runningBackendDiscovery) { fail("first startup run was not tab-only"); return false }
    discovery.triggered()
    if (!s.pendingBackendRefresh || !s.pendingBackendDiscovery || s.pendingBackendForce) { fail("startup discovery did not coalesce unforced"); return false }
    legacyService.startupRefreshPending = false; legacyService.backendProcessKind = "legacy-detection"
    legacyService.reconcileBackendLifecycle(false); legacyService.finishBackendProcess(0)
    if (legacyService.backendProcessKind !== "legacy-detection" || legacyService.pendingBackendRefresh) { fail("legacy settings refresh was dropped before startup discovery"); return false }
    timer(startupEmpty, 10000).triggered()
    if (startupEmpty.backendProcessKind !== "agents-update" || !startupEmpty.runningBackendDiscovery || startupEmpty.startupDiscoveryPending) { fail("empty startup did not discover once"); return false }
    console.log("436_AI_STARTUP", "controlled Timer.triggered: records visible before work; tab-only at nominal 10000ms; queued discovery at 120000ms; empty discovery at 10000ms")
    startupChecked = true; return true
  }
  property int refreshDemandStage: 0
  property double serviceTraceStarted: Date.now()
  Connections {
    target: agentsService
    function onBackendRunningChanged() {
      if (agentsService.backendRunning) console.log("436_AI_COMMAND", Date.now() - root.serviceTraceStarted,
        JSON.stringify(Array.from(agentsService.resources).filter(p => "command" in p && p.command[0] === agentsService.agentsUpdateScript).map(p => p.command)))
    }
  }
  function refreshDemandContract() {
    const s = agentsService
    if (s.backendRunning || s.backendProcessKind !== "") return false
    if (refreshDemandStage === 1) {
      s.backendProcessKind = "agents-update"; s.runningBackendDiscovery = true; s.finishBackendProcess(1)
      if (s.backendRunning || s.pendingBackendRefresh) { fail("failed discovery retried itself"); return false }
      s.requestPeriodicBackend()
      if (s.backendProcessKind !== "agents-update" || s.runningBackendDiscovery) { fail("periodic tab refresh did not start"); return false }
      refreshDemandStage = 2; return false
    }
    if (refreshDemandStage === 2) { s.refreshAll(true); refreshDemandStage = 3; return false }
    if (refreshDemandStage === 3) { refreshDemandStage = 4; console.log("436_AI_DEMAND passed"); return true }
    s.providerOverrides = ["claude", "codex", "grok", "hermes", "opencode"].map(id => ({providerId: id, ready: true}))
    const before = s.agentsUpdateCommand(false), after = s.agentsUpdateCommand(false, false)
    let ok = after.slice(2).join(" ") === "--except opencode --except fireworks claude codex grok hermes"
    console.log("436_AI_TAB_COMMANDS", JSON.stringify({before: before, after: after}))
    s.providerOverrides = []; s.backendProcessKind = "agents-update"; s.runningBackendDiscovery = false
    s.pendingBackendRefresh = false; s.pendingBackendForce = false; s.pendingBackendDiscovery = false
    s.lastDiscoveryStartedAtMs = Date.now(); s.requestPeriodicBackend()
    ok = ok && s.pendingBackendRefresh && !s.pendingBackendDiscovery && !s.pendingBackendForce
    s.lastDiscoveryStartedAtMs = Date.now() - s.agentsDiscoveryInterval; s.requestPeriodicBackend()
    ok = ok && s.pendingBackendDiscovery; s.pendingBackendDiscovery = false
    const records = s.agentRecords; s.agentRecords = ({}); s.providerRevision++; s.requestPeriodicBackend()
    ok = ok && s.pendingBackendDiscovery; s.agentRecords = records; s.providerRevision++
    s.pendingBackendRefresh = false; s.pendingBackendDiscovery = false; s.backendError = ""
    s.finishBackendProcess(1)
    if (!ok || s.backendProcessKind !== "agents-update" || !s.runningBackendDiscovery || s.pendingBackendRefresh) {
      console.log("436_AI_DEMAND_FAILURE", ok, s.backendProcessKind, s.runningBackendDiscovery, s.pendingBackendRefresh)
      fail("tab/discovery coalescing or failed-tab fallback"); return false
    }
    refreshDemandStage = 1; return false
  }

  property bool genericDisabled: false
  property int genericPhase: 0
  property string genericTool: "grok"
  QtObject {
    id: discoveryShell
    property var shellConfig: ({bar: {layout: {left: [{id: "hancore.shibumi.ai", aiTool: root.genericTool,
      providers: {codex: {enabled: !root.genericDisabled}}}]}}})
    function serviceFor(id) { return id === "hancore.shibumi.state" ? agentsState : null }
  }
  Ai.Service {
    id: discoveryService
    shell: discoveryShell; runtimeProbesEnabled: false
    omarchyPath: Quickshell.env("SHIBUMI_TEST_OMARCHY_PATH")
    agentsUsageDirOverride: Quickshell.env("SHIBUMI_TEST_GENERIC_DIR")
  }
  Loader { id: genericMark; active: genericProbe.running && root.genericPhase < 2; sourceComponent: Ai.BarWidget { bar: fakeBar; aiServiceOverride: discoveryService } }
  Process {
    id: mutateRecords
    command: ["bash", "-c", "jq '.id = \"kimi\"' \"$1/agy.json\" > \"$1/kimi.json\"; rm -- \"$1/grok.json\"", "fixture", discoveryService.agentsUsageDir]
    onExited: discoveryService.rescanAgents()
  }
  Timer {
    id: genericProbe; interval: 80; repeat: true
    onTriggered: {
      if (root.refreshDemandStage !== 4) { root.fail("demand checks unfinished"); return }
      const ids = discoveryService.providers.map(p => p.providerId).join(",")
      if (root.genericPhase === 0) {
        const fireworks = discoveryService.providerFor("fireworks")
        const neutral = root.descendants(genericMark.item).filter(item => "fallbackText" in item && item.fallbackText === "smart_toy")
        if (ids !== "agy,claude,codex,fireworks,grok"
            || discoveryService.usagePercent(discoveryService.providerFor("claude")) !== 41
            || discoveryService.usagePercent(discoveryService.providerFor("agy")) !== 29
            || !fireworks || fireworks.ready || fireworks.usageStatusText !== "Sign in to Fireworks"
            || discoveryService.limitWindows(fireworks).length !== 0
            || neutral.length !== 2 || !neutral.every(mark => mark.candidateIndex >= mark.candidates.length))
          return root.fail("generic discovery/order/fraction/status/marks: " + ids)
        root.genericTool = ids.split(",")[0]
        discoveryService.selectTool(ids.split(",").pop())
        root.genericTool = fakeState.selectedTool
        if (discoveryService.selectedTool !== "grok"
            || discoveryService.providers.map(p => p.providerId).join(",") !== ids)
          return root.fail("provider selection reordered the tabs")
        root.genericPhase = 1; root.genericTool = "agy"; fakeBar.background = "#ffffff"
      } else if (root.genericPhase === 1) {
        const marks = root.descendants(genericMark.item).filter(item => "resolvedSource" in item)
        if (marks.length !== 2 || !marks.every(mark => String(mark.resolvedSource).endsWith("/ai/assets/agy.svg")))
          return root.fail("Shibumi Antigravity SVG priority")
        root.genericPhase = 2; emptyAgentsPanel.aiService = discoveryService; root.genericTool = "fireworks"
        root.genericDisabled = true; mutateRecords.running = true
      } else if (root.genericPhase === 2 && ids === "agy,claude,fireworks,kimi") {
        if (emptyAgentsPanel.providerEmptyStateText !== "Authenticate"
            || discoveryService.agentIds.length !== 5 || discoveryService.providerFor("codex") !== null)
          return root.fail("generic removal/addition/disabled id")
        console.log("423_GENERIC", ids, "percent=41/29 status=PASS marks=PASS runtime-add-remove=PASS disabled=PASS")
        if (Quickshell.env("SHIBUMI_TEST_EMPTY_AGENTS_DIR")) { root.genericPhase = 3; discoveryService.agentsUsageDirOverride += "/empty"; Qt.callLater(discoveryService.rescanAgents); return }
        stop(); watchdog.stop(); console.log("ai plugin smoke passed"); Qt.quit()
      } else if ((root.genericPhase === 3 || root.genericPhase === 4) && discoveryService.agentIds.length === 22 && ids === "" && !mutateRecords.running) {
        mutateRecords.command = ["bash", "-c", root.genericPhase === 3 ? "jq '.ready = false | .tierLabel = \"Prepaid\" | .usageStatusText = \"Fireworks unavailable\"' \"$1/fireworks.json\" > \"$1/phantom\"; mv \"$1/phantom\" \"$1/fireworks.json\"" : "jq '.id = \"claude-ready\"' \"$1/../claude.json\" > \"$1/claude-ready.json\"", "fixture", discoveryService.agentsUsageDir]; root.genericPhase++; mutateRecords.running = true
      } else if (root.genericPhase === 5 && discoveryService.agentIds.length === 23 && ids === "claude-ready") {
        if (discoveryService.usagePercent(discoveryService.providerFor("claude-ready")) !== 41) return root.fail("4.5.0 synthetic Claude fraction")
        console.log("423_450_EMPTY", "0/23; phantom Fireworks still 0/23; then 1/24 (claude-ready filename/id)"); stop(); watchdog.stop(); console.log("ai plugin smoke passed"); Qt.quit()
      }
    }
  }

  function linearChannel(value) {
    return value <= 0.04045 ? value / 12.92
      : Math.pow((value + 0.055) / 1.055, 2.4)
  }

  function luminance(color) {
    return 0.2126 * linearChannel(color.r)
      + 0.7152 * linearChannel(color.g)
      + 0.0722 * linearChannel(color.b)
  }

  function contrastRatio(first, second) {
    const firstLuminance = luminance(first)
    const secondLuminance = luminance(second)
    return (Math.max(firstLuminance, secondLuminance) + 0.05)
      / (Math.min(firstLuminance, secondLuminance) + 0.05)
  }

  function composite(foreground, background, opacity) {
    return Qt.rgba(
      foreground.r * opacity + background.r * (1 - opacity),
      foreground.g * opacity + background.g * (1 - opacity),
      foreground.b * opacity + background.b * (1 - opacity), 1)
  }

  function agentsContractMatches() {
    if (!agentsService.agentsBackendActive
        || agentsService.agentsSource !== ""
        || agentsService.modelUsageSource !== ""
        || agentsService.providers.length !== 2
        || agentsService.selectedTool !== fakeState.selectedTool) return false
    const claude = agentsService.providerFor("claude")
    const codex = agentsService.providerFor("codex")
    return claude && codex
      && claude.backend === "omarchy.agents"
      && codex.backend === "omarchy.agents"
      && agentsService.usagePercent(claude) === -1
      && agentsService.usagePercent(codex) === 24
      && claude.rateLimitPercent === -1
      && claude.secondaryRateLimitPercent === -1
      && claude.models.length === 1
      && codex.models.length === 1
      && codex.todayTotalTokens === 1031649
      && codex.latestModel === ""
      && claude.ready && codex.ready
      && agentsService.providerStatusText(codex) === "live"
      && !agentsService.providerHasCurrentData(claude)
      && agentsService.providerCurrentDataMessage(claude)
        === "Run `claude auth login` to restore authoritative usage."
      && agentsService.agentsRefreshInterval === 42000
      && agentsService.providerEnabled("fireworks") === false
      && agentsService.providerEnabled("claude") === true
      && agentsService.resetText(claude, claude.rateLimitResetAt) === ""
      && typeof claude.refresh !== "function"
      && typeof codex.refresh !== "function"
  }

  function codexStatusRecord(ready, withLimits) {
    return JSON.stringify({
      schemaVersion: 1,
      id: "codex",
      name: "Codex",
      ready: ready,
      updatedAt: new Date().toISOString(),
      limits: withLimits
        ? [{ label: "Weekly (7-day)", percent: 0.24, resetsAt: "" }] : [],
      tierLabel: "",
      usageStatusText: withLimits ? "" : "Codex limits unavailable",
      authHelpText: withLimits ? "" : "initialize",
      todayPrompts: 14,
      todaySessions: 2,
      todayTotalTokens: 1031649,
      totalPrompts: 69089,
      totalSessions: 136,
      activeDays: 31,
      modelUsage: { "gpt-test": { inputTokens: 700000 } }
    })
  }

  function advanceCodexStatusProbe() {
    if (codexStatusProbeStage === 0) {
      codexStatusOriginalRecord = agentsService.agentRecords.codex
      codexStatusOriginalTool = fakeState.selectedTool
      fakeState.selectedTool = "codex"
      fakeState.revision++
      agentsState.revision++
      agentsService.applyAgentRecord("codex",
        codexStatusRecord(true, false))
      codexStatusProbeStage = 1
      return false
    }

    const provider = agentsService.providerFor("codex")
    if (!provider) {
      fail("Codex status probe lost its schema-v1 record")
      return false
    }
    if (codexStatusProbeStage === 1) {
      if (agentsService.providerStatusText(provider) !== "partial"
          || emptyAgentsPanel.providerStatusLabel !== "partial"
          || !emptyAgentsPanel.limitsUnavailableVisible
          || agentsService.tooltipText() !== "Codex · partial\nCodex limits unavailable") {
        fail("Codex partial status did not propagate")
        return false
      }
      agentsService.applyAgentRecord("codex",
        codexStatusRecord(true, true))
      codexStatusProbeStage = 2
      return false
    }
    if (codexStatusProbeStage === 2) {
      if (agentsService.providerStatusText(provider) !== "live"
          || emptyAgentsPanel.providerStatusLabel !== "live"
          || agentsService.tooltipText().indexOf("Codex · partial") >= 0) {
        fail("Codex live status did not replace partial")
        return false
      }
      agentsService.applyAgentRecord("codex",
        codexStatusRecord(false, true))
      codexStatusProbeStage = 3
      return false
    }
    if (agentsService.providerStatusText(provider) !== "stale"
        || emptyAgentsPanel.providerStatusLabel !== "stale"
        || agentsService.tooltipText().indexOf("Codex · stale") < 0) {
      fail("Codex stale status did not take precedence")
      return false
    }

    agentsService.agentRecords.codex = codexStatusOriginalRecord
    agentsService.providerRevision++
    fakeState.selectedTool = codexStatusOriginalTool
    fakeState.revision++
    agentsState.revision++
    codexStatusProbePassed = true
    return true
  }

  function failedRefreshKeepsFreshUsage() {
    if (agentsService.backendRunning || agentsService.backendProcessKind !== "")
      return false
    const raw = JSON.parse(codexStatusRecord(true, true))
    raw.id = "claude"; raw.name = "Claude Code"
    agentsService.applyAgentRecord("claude", JSON.stringify(raw))
    // Deliver the same nonzero completion as a timed-out update, without
    // waiting 120 seconds or invoking a real account collector.
    agentsService.backendProcessKind = "agents-update"
    agentsService.backendError = ""
    agentsService.finishBackendProcess(1)
    const fresh = agentsService.providerFor("claude")
    const checks = { freshAfterFailure: fresh && fresh.ready
      && agentsService.usagePercent(fresh) === 24
      && agentsService.providerStatusText(fresh) === "live"
      && emptyAgentsPanel.providerStatusLabel === "live"
      && agentsService.tooltipText() === "Claude Code · live\nWeekly: 24%" }
    const record = agentsService.agentRecords.claude
    const threshold = 2 * agentsService.agentsRefreshInterval
    const boundary = agentsService.providerSnapshot(record,
      record.updatedAtMs + threshold)
    checks.atThreshold = boundary && boundary.ready
      && agentsService.usagePercent(boundary) === 24
      && agentsService.providerStatusText(boundary) === "live"
    // Age the same record in place: only the existing expiry/revision path
    // may invalidate the already cached provider snapshot.
    record.updatedAtMs = Date.now() - threshold - 1
    record.updatedAt = new Date(record.updatedAtMs).toISOString()
    record.expiresAtMs = record.updatedAtMs + 24 * 60 * 60 * 1000
    const revision = agentsService.providerRevision
    agentsService.expireAgentRecords(Date.now())
    const aged = agentsService.providerFor("claude")
    checks.staleByAge = agentsService.providerRevision > revision
      && aged && aged.ready && agentsService.usagePercent(aged) === 24
      && agentsService.providerStatusText(aged) === "stale"
      && emptyAgentsPanel.providerStatusLabel === "stale"
      && agentsService.tooltipText() === "Claude Code · stale\nWeekly: 24%"
    console.log("268_AI_REFRESH_AGE", JSON.stringify(checks))
    return Object.values(checks).every(value => value)
  }

  function readyRecordWithoutCurrentDataAccepted() {
    const recordNow = Date.now()
    const currentUpdatedAt = new Date(recordNow).toISOString()
    const futureUpdatedAt = new Date(recordNow + 1).toISOString()
    const staleUpdatedAt = new Date(
      recordNow - 24 * 60 * 60 * 1000 - 1).toISOString()
    const current = JSON.stringify({
      schemaVersion: 1,
      id: "claude",
      name: "Claude Code",
      ready: true,
      updatedAt: currentUpdatedAt,
      limits: [],
      todayPrompts: 0,
      todaySessions: 0,
      todayTotalTokens: 0,
      totalPrompts: 20,
      totalSessions: 2,
      activeDays: 4,
      modelUsage: { "historical-model": { inputTokens: 5000 } },
      authHelpText: "Authenticate Claude"
    })
    agentsService.applyAgentRecord("claude", current, recordNow)
    const provider = agentsService.providerFor("claude")
    const accepted = provider && provider.ready
      && agentsService.usagePercent(provider) === -1
      && provider.models.length === 1
      && provider.latestModel === ""
      && agentsService.providerCurrentDataMessage(provider)
        === "Authenticate Claude"

    const expiredSnapshotRejected = agentsService.providerSnapshot(
      agentsService.agentRecords.claude,
      recordNow + 24 * 60 * 60 * 1000 + 1) === null

    agentsService.applyAgentRecord("claude", JSON.stringify({
      schemaVersion: 1,
      id: "claude",
      name: "Claude Code",
      ready: true,
      updatedAt: staleUpdatedAt,
      limits: [],
      todayPrompts: 0,
      todaySessions: 0,
      todayTotalTokens: 0,
      totalPrompts: 20,
      totalSessions: 2,
      activeDays: 4,
      modelUsage: {}
    }), recordNow)
    const staleRejected = agentsService.providerFor("claude") === null

    agentsService.applyAgentRecord("claude", JSON.stringify({
      schemaVersion: 1,
      id: "claude",
      name: "Claude Code",
      ready: true,
      updatedAt: futureUpdatedAt,
      limits: [],
      todayPrompts: 0,
      todaySessions: 0,
      todayTotalTokens: 0,
      totalPrompts: 20,
      totalSessions: 2,
      activeDays: 4,
      modelUsage: {}
    }), recordNow)
    const futureRejected = agentsService.providerFor("claude") === null

    agentsService.applyAgentRecord("claude", JSON.stringify({
      schemaVersion: 1,
      id: "claude",
      name: "Claude Code",
      ready: true,
      updatedAt: currentUpdatedAt,
      limits: [],
      modelUsage: {}
    }), recordNow)
    const incompleteRejected = agentsService.providerFor("claude") === null

    agentsService.applyAgentRecord("claude", JSON.stringify({
      schemaVersion: 1,
      id: "claude",
      name: "Claude Code",
      ready: "true",
      updatedAt: currentUpdatedAt,
      limits: {},
      todayPrompts: 0,
      todaySessions: 0,
      todayTotalTokens: 0,
      totalPrompts: 20,
      totalSessions: 2,
      activeDays: 4,
      modelUsage: {}
    }), recordNow)
    const malformedRejected = agentsService.providerFor("claude") === null

    const invalidCounter = JSON.parse(current)
    invalidCounter.todayPrompts = 0.5
    agentsService.applyAgentRecord("claude",
      JSON.stringify(invalidCounter), recordNow)
    const fractionalCounterRejected =
      agentsService.providerFor("claude") === null

    const invalidHelp = JSON.parse(current)
    invalidHelp.authHelpText = { command: "claude auth login" }
    agentsService.applyAgentRecord("claude",
      JSON.stringify(invalidHelp), recordNow)
    const invalidHelpRejected = agentsService.providerFor("claude") === null

    const invalidDate = JSON.parse(current)
    invalidDate.updatedAt = "2026-02-30T12:00:00Z"
    agentsService.applyAgentRecord("claude",
      JSON.stringify(invalidDate), recordNow)
    const invalidCalendarDateRejected =
      agentsService.providerFor("claude") === null

    const emptyNeverUsed = JSON.stringify({
      schemaVersion: 1,
      id: "claude",
      name: "Claude Code",
      ready: true,
      updatedAt: currentUpdatedAt,
      limits: [],
      todayPrompts: 0,
      todaySessions: 0,
      todayTotalTokens: 0,
      totalPrompts: 0,
      totalSessions: 0,
      activeDays: 0,
      modelUsage: {}
    })
    agentsService.applyAgentRecord("claude", emptyNeverUsed, recordNow)
    const neverUsedRejected = agentsService.providerFor("claude") === null

    const promptOnly = JSON.stringify({
      schemaVersion: 1,
      id: "claude",
      name: "Claude Code",
      ready: true,
      updatedAt: currentUpdatedAt,
      limits: [],
      todayPrompts: 1,
      todaySessions: 1,
      todayTotalTokens: 0,
      totalPrompts: 20,
      totalSessions: 2,
      activeDays: 4,
      modelUsage: {}
    })
    agentsService.applyAgentRecord("claude", promptOnly, recordNow)
    const promptProvider = agentsService.providerFor("claude")
    const promptOnlyAccepted = promptProvider
      && promptProvider.todayPrompts === 1
      && promptProvider.todaySessions === 1
      && agentsService.providerHasCurrentData(promptProvider)
      && agentsService.providerCurrentDataMessage(promptProvider) === ""

    let invalidLimitsRejected = true
    const invalidPercents = [-0.1, 2, "0.2"]
    for (let index = 0; index < invalidPercents.length; index++) {
      const invalidLimit = JSON.stringify({
        schemaVersion: 1,
        id: "claude",
        name: "Claude Code",
        ready: true,
        updatedAt: currentUpdatedAt,
        limits: [{ label: "Session (5-hour)",
          percent: invalidPercents[index], resetsAt: "" }],
        todayPrompts: 0,
        todaySessions: 0,
        todayTotalTokens: 0,
        totalPrompts: 20,
        totalSessions: 2,
        activeDays: 4,
        modelUsage: {}
      })
      agentsService.applyAgentRecord("claude", invalidLimit, recordNow)
      if (agentsService.providerFor("claude") !== null)
        invalidLimitsRejected = false
    }

    agentsService.applyAgentRecord("claude", current, recordNow)
    return accepted && expiredSnapshotRejected && staleRejected && futureRejected
      && incompleteRejected && malformedRejected && fractionalCounterRejected
      && invalidHelpRejected && invalidCalendarDateRejected && neverUsedRejected
      && promptOnlyAccepted && invalidLimitsRejected
  }

  function openCodeParserContract() {
    const currentDay = openCodeParserProbe.localDay()
    const success = JSON.stringify({
      ready: true,
      "5h-utilization": "0.25",
      "7d-utilization": "0.10",
      _day: currentDay,
      _today_tokens: 150,
      _today_prompts: 2, _today_sessions: 3,
      _recent_days: [{ date: currentDay, messageCount: 150 }],
      _tokens_used: 200,
      _rate_per_hour: 50,
      _model: "current-model",
      _models: [{ name: "current-model", total: 150, pct: 100 }],
      _plan: "local messages",
      status: "allowed"
    })
    openCodeParserProbe.parseScannerOutput(success)
    const loaded = openCodeParserProbe.ready
      && openCodeParserProbe.todayTotalTokens === 150
      && openCodeParserProbe.todayPrompts === 2 && openCodeParserProbe.todaySessions === 3
      && JSON.stringify(openCodeParserProbe.recentDays) === JSON.stringify(JSON.parse(success)._recent_days)
      && openCodeParserProbe.windowTokens === 200
      && openCodeParserProbe.hourlyTokens === 50
      && openCodeParserProbe.latestModel === "current-model"
      && openCodeParserProbe.models.length === 1
      && openCodeParserProbe.dataDay === currentDay

    openCodeParserProbe.handleLocalMidnight()
    const midnightCleared = openCodeParserProbe.todayTotalTokens === 0
      && openCodeParserProbe.todayPrompts === 0 && openCodeParserProbe.todaySessions === 0
      && openCodeParserProbe.recentDays[0].date === currentDay
      && openCodeParserProbe.latestModel === ""
      && openCodeParserProbe.models.length === 0
      && openCodeParserProbe.dataDay === ""
      && openCodeParserProbe.windowTokens === 200
      && !openCodeParserProbe.midnightRefreshPending

    openCodeParserProbe.parseScannerOutput(success)
    openCodeParserProbe.parseScannerOutput('{"ready":false}')
    const unavailableCleared = !openCodeParserProbe.ready
      && openCodeParserProbe.todayPrompts === 0 && openCodeParserProbe.todaySessions === 0 && openCodeParserProbe.recentDays.length === 0
      && openCodeParserProbe.rateLimitPercent === -1
      && openCodeParserProbe.secondaryRateLimitPercent === -1
      && openCodeParserProbe.todayTotalTokens === 0
      && openCodeParserProbe.windowTokens === 0
      && openCodeParserProbe.hourlyTokens === 0
      && openCodeParserProbe.latestModel === ""
      && openCodeParserProbe.models.length === 0

    openCodeParserProbe.parseScannerOutput(success)
    openCodeParserProbe.parseScannerOutput("not-json")
    const malformedCleared = !openCodeParserProbe.ready
      && openCodeParserProbe.todayPrompts === 0 && openCodeParserProbe.todaySessions === 0 && openCodeParserProbe.recentDays.length === 0
      && openCodeParserProbe.todayTotalTokens === 0
      && openCodeParserProbe.windowTokens === 0
      && openCodeParserProbe.latestModel === ""
      && openCodeParserProbe.models.length === 0
    return loaded && midnightCleared && unavailableCleared && malformedCleared
  }

  function legacyContractMatches() {
    if (legacyService.agentsBackendActive
        || legacyService.modelUsageSource === ""
        || legacyService.providers.length !== 2) return false
    const claude = legacyService.providerFor("claude")
    const codex = legacyService.providerFor("codex")
    return claude && codex
      && claude.providerName === "Legacy Claude"
      && codex.providerName === "Legacy Codex"
      && legacyService.usagePercent(claude) === 10
      && legacyService.usagePercent(codex) === 20
  }

  function iconContractMatches(widget, expected) {
    const customFillActive = expected.customFill
    const expectedBase = customFillActive
      ? fakeBar.background : fakeBar.foreground
    const expectedUsage = customFillActive
      ? fakeBar.background : fakeBar.urgent
    const customBaseContrast = root.contrastRatio(
      root.composite(expectedBase, fakeBar.customFill, expected.baseOpacity),
      fakeBar.customFill)
    const glyphWidth = expected.providerId === "opencode" ? 15
      : expected.providerId === "codex" ? 14 : 15
    const glyphHeight = expected.providerId === "opencode" ? 10
      : expected.providerId === "codex" ? 14 : 15
    const glyphOffset = 0
    const contentOffset = expected.providerId === "codex" ? -1 : 0
    return widget.providerId === expected.providerId
      && widget.providerIconSlotWidth === 20
      && widget.providerIconSlotHeight === 16
      && widget.claudeGlyphPixelSize === 15
      && widget.providerGlyphWidth === glyphWidth
      && widget.providerGlyphHeight === glyphHeight
      && widget.providerGlyphHorizontalOffset === glyphOffset
      && widget.providerContentHorizontalOffset === contentOffset
      && widget.providerGlyphHorizontalOffset
        + widget.providerContentHorizontalOffset === contentOffset
      && widget.tokens.v2Shell === expected.v2Shell
      && widget.customFillActive === customFillActive
      && Math.abs(Number(widget.baseIconOpacity) - expected.baseOpacity) < 0.001
      && Qt.colorEqual(widget.baseIconColor, expectedBase)
      && Qt.colorEqual(widget.usageIconColor, expectedUsage)
      && (!customFillActive || customBaseContrast >= 3)
      && (expected.providerId !== "claude"
        || widget.claudeLayersAligned === true)
  }

  QtObject {
    id: claudeProvider
    property string providerId: "claude"
    property string providerName: "Claude Code"
    property bool ready: true
    property real rateLimitPercent: 0.025
    property string rateLimitLabel: "Session (5-hour)"
    property string rateLimitResetAt: ""
    property real secondaryRateLimitPercent: -1
    property string secondaryRateLimitLabel: ""
    property string secondaryRateLimitResetAt: ""
    property real todayTotalTokens: 0
    property real windowTokens: 0
    property real hourlyTokens: 0
    property var models: []
    property string tierLabel: "Max 5x"
    property string usageStatusText: ""
    property string latestModel: ""
    property int refreshCount: 0
    function refresh(_force) { refreshCount++ }
    function formatResetTime(_timestamp) { return "" }
  }

  QtObject {
    id: codexProvider
    property string providerId: "codex"
    property string providerName: "Codex"
    property bool ready: true
    property real rateLimitPercent: 0.13
    property string rateLimitLabel: "Weekly"
    property string rateLimitResetAt: ""
    property real secondaryRateLimitPercent: -1
    property string secondaryRateLimitLabel: ""
    property string secondaryRateLimitResetAt: ""
    property real todayTotalTokens: 1200
    property real windowTokens: 0
    property real hourlyTokens: 0
    property var models: []
    property string tierLabel: "prolite"
    property string usageStatusText: "Allowed"
    property string latestModel: "gpt-test"
    property int refreshCount: 0
    function refresh(_force) { refreshCount++ }
    function formatResetTime(_timestamp) { return "" }
  }

  QtObject {
    id: openCodeProvider
    property string providerId: "opencode"
    property string providerName: "OpenCode"
    property bool ready: true
    property real rateLimitPercent: 22
    property string rateLimitLabel: "5h soft cap"
    property string rateLimitResetAt: ""
    property real secondaryRateLimitPercent: 8
    property string secondaryRateLimitLabel: "7d soft cap"
    property string secondaryRateLimitResetAt: ""
    property real todayTotalTokens: 400
    property real windowTokens: 2300
    property real hourlyTokens: 180
    property var models: [
      ({ name: "test/model-a", totalLabel: "2.3K", inputLabel: "1.4K",
        outputLabel: "700", reasoningLabel: "200", cacheReadLabel: "80",
        cacheWriteLabel: "20", todayLabel: "900", pct: 100 }),
      ({ name: "test/model-b", totalLabel: "1.1K", inputLabel: "700",
        outputLabel: "400", reasoningLabel: "0", cacheReadLabel: "0",
        cacheWriteLabel: "0", todayLabel: "300", pct: 48 })
    ]
    property string tierLabel: "Local messages"
    property string usageStatusText: "Local activity"
    property string latestModel: "local-test"
    property int refreshCount: 0
    function refresh(_force) { refreshCount++ }
    function formatResetTime(_timestamp) { return "" }
  }

  QtObject {
    id: fakeState
    property int revision: 0
    property string selectedTool: "claude"
    property bool g7Enabled: true
    property var providerPatch: ({})
    function groupEnabled(groupId) {
      return groupId === "G7" ? g7Enabled : true
    }
    function setWidgetSetting(groupId, moduleId, key, value) {
      if (groupId === "G7" && moduleId === "hancore.shibumi.ai" && key === "providers") {
        providerPatch = value; return true
      }
      if (groupId !== "G7" || moduleId !== "hancore.shibumi.ai"
          || key !== "aiTool") return false
      selectedTool = String(value || "")
      revision++
      return true
    }
  }

  QtObject {
    id: delayedSelectionState
    property string confirmedTool: "claude"
    property string previewTool: confirmedTool
    property var requestedConfig: ({
      widgets: ({
        G7: ({
          "hancore.shibumi.ai": ({ aiTool: previewTool })
        })
      })
    })
    function groupEnabled(_groupId) { return true }
    function setWidgetSetting(groupId, moduleId, key, value) {
      if (groupId !== "G7" || moduleId !== "hancore.shibumi.ai"
          || key !== "aiTool") return false
      previewTool = String(value || "")
      return true
    }
  }

  QtObject {
    id: delayedSelectionBar
    function registeredWidgetSource(_id) { return "" }
    function widgetSettings(groupId, moduleId) {
      if (groupId !== "G7" || moduleId !== "hancore.shibumi.ai") return ({})
      return ({ aiTool: delayedSelectionState.confirmedTool,
        providers: ({ claude: ({ enabled: true }),
          codex: ({ enabled: true }), opencode: ({ enabled: true }) }) })
    }
  }

  QtObject {
    id: delayedSelectionShell
    property var bar: delayedSelectionBar
    function serviceFor(pluginId) {
      return pluginId === "hancore.shibumi.state"
        ? delayedSelectionState : null
    }
  }

  QtObject {
    id: agentsState
    property int revision: 0
    property bool g7Enabled: true
    function groupEnabled(groupId) {
      return groupId === "G7" ? g7Enabled : true
    }
    function setWidgetSetting(groupId, moduleId, key, value) {
      return fakeState.setWidgetSetting(groupId, moduleId, key, value)
    }
  }

  QtObject {
    id: agentsShell
    property var bar: fakeBar
    function serviceFor(pluginId) {
      return pluginId === "hancore.shibumi.state" ? agentsState : null
    }
  }

  QtObject {
    id: missingStateShell
    property var bar: genericBar
    function serviceFor(_pluginId) { return null }
  }

  QtObject {
    id: genericBar
  }

  QtObject {
    id: genericShell
    property var bar: genericBar
    property var shellConfig: ({
      bar: {
        layout: {
          left: [
            { id: "omarchy.agents", refreshIntervalSec: 31,
              providers: { claude: { enabled: false } } },
            { id: "hancore.shibumi.ai", refreshIntervalSec: 33,
              providers: { claude: { enabled: true },
                codex: { enabled: false } } }
          ],
          center: [],
          right: []
        }
      }
    })
    function serviceFor(pluginId) {
      return pluginId === "hancore.shibumi.state" ? agentsState : null
    }
  }

  QtObject {
    id: fakeShell
    property var bar: fakeBar
    function serviceFor(pluginId) {
      if (pluginId === "hancore.shibumi.state") return fakeState
      if (pluginId === "hancore.shibumi.ai") return aiService
      return null
    }
  }

  QtObject {
    id: legacyBar
    function registeredWidgetSource(_id) { return "" }
    function widgetSettings(groupId, moduleId) {
      if (groupId !== "G7" || moduleId !== "hancore.shibumi.ai") return ({})
      return ({ aiTool: fakeState.selectedTool,
        providers: { claude: { enabled: true }, codex: { enabled: true } } })
    }
  }

  QtObject {
    id: legacyShell
    property var bar: legacyBar
    function serviceFor(pluginId) {
      return pluginId === "hancore.shibumi.state" ? fakeState : null
    }
  }

  Item {
    id: fakeBar
    visible: false
    width: 0
    height: 0
    property int routeCalls: 0
    function summonBarWidget(id) { routeCalls++; firstLoader.item.open(); return id === "hancore.shibumi.ai" }
    function hideBarWidget(id) { routeCalls++; firstLoader.item.close(); return id === "hancore.shibumi.ai" }
    function isBarWidgetOpen(id) { return id === "hancore.shibumi.ai" && firstLoader.item.opened }
    property bool vertical: false
    property int barSize: 35
    property string position: "top"
    property string fontFamily: "monospace"
    property color foreground: "#eeeeee"
    property color barForeground: foreground
    property color background: "#111111"
    property color customFill: "#929292"
    property color urgent: "#dd7788"
    property bool foregroundAnimationEnabled: false
    property bool v2ShellMode: false
    property bool customFillEnabled: false
    property bool agentsDisabled: false
    property var shell: fakeShell
    property var activePopout: null
    function widgetHasFill(_settings) {
      return fakeBar.customFillEnabled
    }
    function widgetContentColor(_settings, fallback) {
      return fakeBar.customFillEnabled ? fakeBar.background : fallback
    }
    property var visualTokens: ({
      slotHeight: 28,
      pillHeight: 24,
      pillRadius: 12,
      pillPaddingX: 9,
      pill: "#332f2f",
      pillBorder: "#555050",
      pillBorderWidth: 1,
      pillShadow: "#000000",
      shadowEnabled: false,
      compactGap: 5,
      labelSize: 12,
      panelBackground: "#181616",
      panelBorder: "#555050",
      panelBorderWidth: 1,
      panelRadius: 12,
      tileRadius: 10,
      sumi: "#999999",
      sumiHi: "#bbbbbb",
      separator: "#555555",
      fillIdle: "#221f1f",
      fillHover: "#33282a",
      fillActive: "#443034",
      fillPrimaryHover: "#ee8899",
      ink: fakeBar.foreground,
      seal: fakeBar.urgent,
      v2Shell: fakeBar.v2ShellMode,
      widgetHasFill: fakeBar.widgetHasFill,
      widgetContentColor: fakeBar.widgetContentColor
    })
    function registeredWidgetSource(_id) { return "" }
    function widgetSettings(groupId, moduleId) {
      if (groupId !== "G7") return ({})
      if (moduleId === "omarchy.agents") return ({
        refreshIntervalSec: 42,
        providers: {
          claude: { enabled: false },
          codex: { enabled: !fakeBar.agentsDisabled },
          fireworks: { enabled: false }
        }
      })
      return moduleId === "hancore.shibumi.ai" ? ({
        aiTool: fakeState.selectedTool,
        providers: { claude: { enabled: !fakeBar.agentsDisabled } }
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
    function requestPopout(owner) { activePopout = owner }
    function releasePopout(owner) { if (activePopout === owner) activePopout = null }
    function switchPanelFrom(_owner, _direction) { return false }
    function targetBelongsToWindow(_target, _window) { return true }
  }

  Ai.OpenCodeProvider {
    id: openCodeParserProbe
    enabled: false
  }

  Ai.OpenCodeProvider {
    id: midnightRaceProbe
    enabled: true
    scannerCommandOverride: ["/bin/sh", "-c",
      "sleep 0.5; printf '{\"ready\":false}\\n'"]
    onScanGenerationChanged: root.midnightRaceStage = scanGeneration
  }

  Ai.Service {
    id: aiService
    shell: fakeShell
    runtimeProbesEnabled: false
    providerOverrides: [claudeProvider, codexProvider, openCodeProvider]
  }

  Ai.Service {
    id: delayedSelectionService
    shell: delayedSelectionShell
    runtimeProbesEnabled: false
    providerOverrides: [claudeProvider, codexProvider, openCodeProvider]
  }

  Ai.Service {
    id: agentsService
    shell: agentsShell
    agentRecordExpiryCheckIntervalMs: 20
    omarchyPath: Quickshell.env("SHIBUMI_TEST_OMARCHY_PATH")
    agentsUsageDirOverride: Quickshell.env("SHIBUMI_TEST_AGENT_USAGE_DIR")
  }

  Ai.Service {
    id: missingStateService
    shell: missingStateShell
    agentsSourceOverride: "file:///fixture/agents/Panel.qml"
    agentsUsageDirOverride: Quickshell.env("SHIBUMI_TEST_AGENT_USAGE_DIR")
  }

  Ai.Service {
    id: genericService
    shell: genericShell
    runtimeProbesEnabled: false
    agentsSourceOverride: "file:///fixture/agents/Panel.qml"
    agentsUsageDirOverride: Quickshell.env("SHIBUMI_TEST_AGENT_USAGE_DIR")
  }

  Ai.Service {
    id: legacyService
    shell: legacyShell
    modelUsageSourceOverride:
      Quickshell.env("SHIBUMI_TEST_MODEL_USAGE_SOURCE")
  }

  Item {
    id: emptyPanelAnchor
    visible: false
    width: 1
    height: 1
  }

  QtObject {
    id: emptyPanelOwner
    property bool opened: false
    function close() { opened = false }
    function switchPanel(_direction) { return false }
  }

  Ai.AiUsagePanel {
    id: emptyAgentsPanel
    anchorItem: emptyPanelAnchor
    bar: fakeBar
    ownerWidget: emptyPanelOwner
    aiService: agentsService
  }

  Loader {
    id: firstLoader
    active: true
    sourceComponent: Component {
      Ai.BarWidget {
        bar: fakeBar
        panelSource: Qt.resolvedUrl("fixtures/AiTestPanel.qml")
      }
    }
  }

  Loader {
    id: secondLoader
    active: true
    sourceComponent: Component {
      Ai.BarWidget {
        bar: fakeBar
        panelSource: Qt.resolvedUrl("fixtures/AiTestPanel.qml")
      }
    }
  }

  Timer {
    id: watchdog
    interval: 6000
    running: true
    onTriggered: root.fail("timeout in phase " + root.phase
      + " first=" + firstLoader.item + " second=" + secondLoader.item)
  }

  Timer {
    interval: 80
    repeat: true
    running: true
    onTriggered: {
      if (!root.startupChecked && !root.checkStartup()) return
      if (!root.midnightRacePassed) {
        root.midnightRaceTicks++
        if (root.midnightRaceStage === 1
            && midnightRaceProbe.scannerRunning) {
          midnightRaceProbe.handleLocalMidnight()
          if (!midnightRaceProbe.midnightRefreshPending
              || midnightRaceProbe.scanGeneration !== 1)
            return root.fail("OpenCode midnight started a parallel scanner")
          root.midnightRaceStage = -1
        } else if (root.midnightRaceStage === 2
            && midnightRaceProbe.scannerRunning) {
          if (midnightRaceProbe.midnightRefreshPending)
            return root.fail("OpenCode pending midnight refresh stayed queued")
          root.midnightRacePassed = true
          midnightRaceProbe.enabled = false
        } else if (root.midnightRaceStage > 2) {
          return root.fail("OpenCode midnight queued more than one refresh")
        } else if (root.midnightRaceTicks >= 30) {
          return root.fail("OpenCode midnight refresh race timed out")
        }
      }
      if (root.phase > 0 && root.refreshDemandStage < 4) root.refreshDemandContract()
      root.ticks++
      const first = firstLoader.item
      const second = secondLoader.item
      if (!first || (root.phase <= root.iconMatrix.length + 1 && !second)
          || (!root.waitingExpiryProbe
            && agentsService.providers.length !== 2)
          || genericService.providers.length !== 1
          || legacyService.providers.length !== 2
          || !root.midnightRacePassed) {
        if (root.ticks >= 20)
          root.fail("widget/agents fixtures did not resolve")
        return
      }
      if (root.ticks < 3) return

      if (root.phase < root.iconMatrix.length) {
        const expected = root.iconMatrix[root.phase]
        if (root.phase === 0) {
          if (delayedSelectionService.selectedTool !== "claude"
              || !delayedSelectionService.selectTool("codex")
              || delayedSelectionService.selectedTool !== "codex"
              || delayedSelectionState.confirmedTool !== "claude")
            return root.fail("AI selection did not preview before persistence readback")
          delayedSelectionState.previewTool = "claude"
          if (!root.compactTooltipContract()) return root.fail("compact selected-provider tooltip or unavailable panel")
        }
        if (!first.visible || !second.visible || first.aiService !== aiService
            || second.aiService !== aiService
            || !root.iconContractMatches(first, expected)
            || !root.iconContractMatches(second, expected)
            || fakeState.selectedTool !== expected.providerId
            || fakeState.revision !== root.phase)
          return root.fail("provider/variant/custom-fill matrix phase " + root.phase)
        if (root.phase === 0
            && (first.usagePercent !== 3 || first.steppedPercent !== 5
              || aiService.providers.length !== 3
              || aiService.detectionReady
              || !root.agentsContractMatches()
              || !root.legacyContractMatches()
              || missingStateService.serviceActive
              || missingStateService.providers.length !== 0
              || genericService.agentsRefreshInterval !== 33000
              || !genericService.providerEnabled("claude")
              || genericService.providerEnabled("codex")
              || genericService.providerFor("claude") === null
              || genericService.providerFor("codex") !== null
              || emptyAgentsPanel.renderedProviderCount !== 2
              || emptyAgentsPanel.providerEmptyStateText
                !== "Run `claude auth login` to restore authoritative usage."
              || emptyAgentsPanel.primaryUsageVisible
              || emptyAgentsPanel.secondaryUsageVisible
              || emptyAgentsPanel.renderedModelCount !== 1
              || first.childPanelWidget("omarchy.agents") !== first
              || first.tooltipText !== "Claude Code · live\nSession: 3%"
              || !root.openCodeParserContract()))
          return root.fail("Claude/agents provider metadata")
        if (root.phase === 0) {
          agentsState.g7Enabled = false
          agentsState.revision++
          if (agentsService.serviceActive
              || agentsService.providers.length !== 0)
            return root.fail("disabled G7 retained backend work")
          agentsState.g7Enabled = true
          agentsState.revision++
          fakeBar.agentsDisabled = true
          const probeCommand = agentsService.agentsUpdateCommand(false)
          if (probeCommand.slice(2).join(" ") !== "--except opencode --except claude --except codex --except fireworks")
            return root.fail("disabled/owned collectors were not excluded")
          fakeBar.agentsDisabled = false
          legacyService.refreshAll(true)
        }
        if (root.phase === 0) root.stableProviderWidth = first.implicitWidth
        else if (first.implicitWidth !== root.stableProviderWidth
            || second.implicitWidth !== root.stableProviderWidth)
          return root.fail("provider switch changed the stable icon slot width")

        const nextPhase = root.phase + 1
        if (nextPhase < root.iconMatrix.length) {
          const next = root.iconMatrix[nextPhase]
          fakeBar.v2ShellMode = next.v2Shell
          fakeBar.customFillEnabled = next.customFill
          aiService.selectTool(next.providerId)
        } else {
          fakeBar.customFillEnabled = false
          first.interactionTarget.triggerPress(Qt.MiddleButton)
        }
        root.phase++
        root.ticks = 0
      } else if (root.phase === root.iconMatrix.length) {
        if (first.providerId !== "claude" || second.providerId !== "claude"
            || fakeState.selectedTool !== "claude"
            || fakeState.revision !== root.iconMatrix.length)
          return root.fail("middle-click provider cycle")
        first.interactionTarget.triggerPress(Qt.RightButton)
        first.open()
        second.open()
        root.phase++
        root.ticks = 0
      } else if (root.phase === root.iconMatrix.length + 1) {
        if (claudeProvider.refreshCount !== 1 || codexProvider.refreshCount !== 1
            || openCodeProvider.refreshCount !== 1
            || !first.panelLoaded || !second.panelLoaded
            || first.panelItem === second.panelItem)
          return root.fail("refresh forwarding or screen-local panels")
        first.close()
        secondLoader.active = false
        root.phase++
        root.ticks = 0
      } else {
        if (root.waitingBackendTransition) {
          if (agentsService.backendRunning
              || agentsService.backendProcessKind !== ""
              || agentsService.pendingBackendRefresh) {
            if (root.ticks >= 20)
              return root.fail("queued backend transition did not complete")
            return
          }
          if (agentsService.runningSettingsGeneration
                !== agentsService.providerSettingsGeneration
              || agentsService.providerFor("claude") === null
              || agentsService.providerFor("codex") === null)
            return root.fail("queued Agents update did not become current")
          emptyAgentsPanel.aiService = aiService; emptyPanelOwner.opened = true
          stop()
          root.compactDailyTokenLabels()
          return
        }
        if (first.panelLoaded || secondLoader.item !== null
            || root.clickTargets.length !== 1)
          return root.fail("panel/widget teardown")
        if (!root.codexStatusProbePassed) {
          root.advanceCodexStatusProbe()
          root.ticks = 0
          return
        }
        if (!root.waitingExpiryProbe) {
          if (!root.readyRecordWithoutCurrentDataAccepted())
            return root.fail("ready empty/stale agents record contract")
          root.expiryProbeRecord = agentsService.agentRecords.claude
          const expiringRecord = ({})
          for (const key in root.expiryProbeRecord)
            expiringRecord[key] = root.expiryProbeRecord[key]
          expiringRecord.expiresAtMs = Date.now() + 30
          agentsService.agentRecords.claude = expiringRecord
          agentsService.providerRevision++
          root.waitingExpiryProbe = true
          root.ticks = 0
          return
        }
        if (agentsService.providerFor("claude") !== null) {
          if (root.ticks >= 20)
            return root.fail("loaded agent record expiry timer")
          return
        }
        if (!root.failedRefreshKeepsFreshUsage())
          return root.fail("failed refresh or stale status hid valid Claude usage")
        agentsService.agentRecords.claude = root.expiryProbeRecord
        agentsService.providerRevision++
        root.waitingExpiryProbe = false
        const backendGeneration = agentsService.providerSettingsGeneration
        agentsService.modelUsageSourceOverride =
          Quickshell.env("SHIBUMI_TEST_MODEL_USAGE_SOURCE")
        agentsService.agentsBackendUnavailable = true
        if (agentsService.agentsBackendActive
            || agentsService.modelUsageSource === ""
            || agentsService.providerSettingsGeneration <= backendGeneration
            || agentsService.backendProcessKind !== "legacy-detection")
          return root.fail("Agents to legacy transition was not reconciled")
        agentsService.agentsBackendUnavailable = false
        if (!agentsService.agentsBackendActive
            || agentsService.modelUsageSource !== ""
            || !agentsService.pendingBackendRefresh)
          return root.fail("legacy to Agents transition was not reconciled")
        if (legacyService.providerFor("claude").usageStatusText !== "refreshed"
            || legacyService.providerFor("codex").usageStatusText !== "refreshed")
          return root.fail("legacy fallback did not forward refresh")
        agentsService.applyAgentRecord("claude",
          '{"schemaVersion":2,"id":"claude","updatedAt":"2099-08-12T00:00:00Z"}')
        agentsService.applyAgentRecord("codex",
          '{"schemaVersion":1,"id":"claude","updatedAt":"2099-08-12T00:00:00Z"}')
        if (agentsService.providerFor("claude") !== null
            || agentsService.providerFor("codex") !== null)
          return root.fail("malformed agents records did not fail closed")
        root.waitingBackendTransition = true
        root.ticks = 0
      }
    }
  }
}
