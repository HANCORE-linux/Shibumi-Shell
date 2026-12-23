pragma ComponentBehavior: Bound

import QtQuick
import QtQml.Models
import Quickshell
import Quickshell.Io
import "../hancore.shibumi.state/runtime" as SuiteRuntime
import "AgentUsageModel.js" as AgentUsageModel

// One process-wide provider owner. Current Omarchy agent collectors publish
// primitive JSON records which this service normalizes for every output. On
// pinned older hosts, the legacy model-usage providers remain an exclusive
// fallback. No host panel or screen-local worker is instantiated.
Item {
  id: root

  property string omarchyPath: ""
  property var shell: null
  property var manifest: null
  SuiteRuntime.HostShell { id: suiteShell; host: root.shell }
  SuiteRuntime.Provider {
    pluginId: "hancore.shibumi.ai"
    implementationVersion: "0.2.11"
    owner: root
    host: root.shell
    manifest: root.manifest
  }
  property bool runtimeProbesEnabled: true
  property var providerOverrides: []
  property string agentsSourceOverride: ""
  property string agentsUsageDirOverride: ""
  property string modelUsageSourceOverride: ""

  readonly property var bar: shell ? shell.bar : null
  readonly property var stateService: suiteShell.serviceFor("hancore.shibumi.state")

  property bool detectionReady: false
  // Wall-clock expiry is rechecked at this bounded interval while Agents
  // records exist. This also handles suspend/resume and system-time jumps.
  property int agentRecordExpiryCheckIntervalMs: 60 * 1000
  property bool claudeAvailable: false
  property bool codexAvailable: false
  property bool openCodeAvailable: false
  property var agentIds: []
  property var agentRecords: ({})
  property bool pendingAgentScan: false
  // Current third-party PluginShellApi instances intentionally do not expose
  // the host registry. Prefer the current agents backend when the host root is
  // available; the bounded wrapper returns 66 only when that backend itself is
  // absent, which switches this process to the pinned legacy fallback.
  property bool agentsBackendUnavailable: false
  readonly property double nextAgentRecordExpiryAtMs: {
    const expiries = []
    void(providerRevision)
    for (const id of Object.keys(agentRecords)) {
      const record = agentRecords[id]
      if (record && Number(record.expiresAtMs) > 0)
        expiries.push(Number(record.expiresAtMs))
    }
    return expiries.length > 0 ? Math.min.apply(null, expiries) : 0
  }
  property int providerRevision: 0
  property string backendProcessKind: ""
  property string backendOutput: ""
  property string backendError: ""
  property bool pendingBackendRefresh: false
  property bool pendingBackendForce: false
  property bool pendingBackendDiscovery: false
  property bool runningBackendDiscovery: true
  property double lastDiscoveryStartedAtMs: 0
  property double cachedDiscoveryAtMs: 0
  property bool startupProviderEnablementChanged: false
  // Admission/host injection can change the lifecycle signature after completion;
  // only a change to the enabled provider set invalidates the cached discovery.
  readonly property string disabledProviderSignature: Object.keys(settings.providers || {})
    .filter(id => !providerEnabled(id)).sort().join(",")
  onDisabledProviderSignatureChanged: if (providerSettingsReady) startupProviderEnablementChanged = true
  readonly property int agentsDiscoveryInterval: 6 * 60 * 60 * 1000
  readonly property int startupRefreshDelayMs: 10 * 1000
  readonly property int startupDiscoveryDelayMs: 120 * 1000
  property bool startupRefreshPending: true
  property bool startupDiscoveryPending: true
  readonly property var tabProviderIds: providers.filter(provider =>
    provider.providerId !== "opencode" && providerEnabled(provider.providerId))
    .map(provider => provider.providerId)
  property bool providerSettingsReady: false
  property int providerSettingsGeneration: 0
  property int runningSettingsGeneration: 0
  readonly property bool backendRunning: backendProcess.running

  readonly property string agentsSource: String(agentsSourceOverride || "")
    || standardWidgetSource("omarchy.agents")
  readonly property bool agentsBackendActive: !agentsBackendUnavailable
    && (agentsSource !== "" || String(omarchyPath || "") !== "")
  readonly property string agentsUsageDir: String(agentsUsageDirOverride || "")
    || (Quickshell.env("XDG_STATE_HOME")
      || (Quickshell.env("HOME") || "") + "/.local/state")
      + "/omarchy/agents/usage"
  readonly property string modelUsageSource: !agentsBackendActive
    ? String(modelUsageSourceOverride || "")
      || (bar && typeof bar.registeredWidgetSource === "function"
        ? String(bar.registeredWidgetSource("omarchy.model-usage") || "") : "")
      || standardWidgetSource("omarchy.model-usage")
    : ""
  readonly property url claudeSource: providerUrl("Claude.qml")
  readonly property url codexSource: providerUrl("Codex.qml")
  readonly property var settings: {
    if (stateService) void(stateService.revision)
    if (shell && "shellConfig" in shell) void(shell.shellConfig)
    const aliasId = agentsBackendActive
      ? "omarchy.agents" : "omarchy.model-usage"
    const aliasSettings = bar && typeof bar.widgetSettings === "function"
      ? bar.widgetSettings("G7", aliasId)
      : configuredEntrySettings(aliasId)
    const localSettings = bar && typeof bar.widgetSettings === "function"
      ? bar.widgetSettings("G7", "hancore.shibumi.ai")
      : configuredEntrySettings("hancore.shibumi.ai")
    return mergeSettings(aliasSettings, localSettings)
  }
  // Tool choice is presentation state. Reflect the latest admitted request so
  // pointer/keyboard selection is immediate, while provider enablement and all
  // backend work continue to follow confirmed settings above.
  readonly property string requestedTool: {
    const requested = stateService && stateService.requestedConfig
      ? stateService.requestedConfig : null
    const group = requested && requested.widgets
      ? requested.widgets.G7 : null
    const local = group && typeof group === "object"
      && !Array.isArray(group)
      && group["hancore.shibumi.ai"]
      && typeof group["hancore.shibumi.ai"] === "object"
      && !Array.isArray(group["hancore.shibumi.ai"])
        ? group["hancore.shibumi.ai"] : null
    const value = local
      && Object.prototype.hasOwnProperty.call(local, "aiTool")
        ? local.aiTool : settings.aiTool || settings.tool || "claude"
    return String(value).toLowerCase()
  }
  readonly property int agentsRefreshInterval: Math.max(30,
    Number(settings.refreshIntervalSec) || 900) * 1000
  readonly property string agentsUpdateScript: String(
    Qt.resolvedUrl("scripts/agents-update")).replace("file://", "")
  readonly property bool serviceActive: {
    if (stateService && "revision" in stateService)
      void(stateService.revision)
    return stateService && typeof stateService.groupEnabled === "function"
      ? stateService.groupEnabled("G7") : false
  }
  readonly property string providerEnablementSignature:
    JSON.stringify({
      providers: settings.providers || ({}),
      active: serviceActive,
      probes: runtimeProbesEnabled,
      agentsSource: agentsSource,
      agentsUnavailable: agentsBackendUnavailable,
      legacySource: modelUsageSource
    })
  readonly property bool anyProviderEnabled: agentsBackendActive
    || providerEnabled("claude") || providerEnabled("codex")
      || providerEnabled("opencode")
  readonly property var providers: {
    void(providerRevision)
    void(settings)
    const result = []
    if (!serviceActive) return result
    if (Array.isArray(providerOverrides) && providerOverrides.length > 0) {
      appendProviderSnapshots(result, providerOverrides)
      return orderProviders(result)
    }
    if (agentsBackendActive) {
      for (const id of Object.keys(agentRecords))
        appendProviderSnapshot(result, agentRecords[id])
    } else {
      appendProviderSnapshot(result, claudeLoader.item)
      appendProviderSnapshot(result, codexLoader.item)
    }
    if (openCodeProvider.enabled) appendProviderSnapshot(result, openCodeProvider)
    return orderProviders(result)
  }
  readonly property string selectedTool: resolveTool(requestedTool)
  readonly property var selectedProvider: providerFor(selectedTool)
  readonly property bool refreshing: {
    void(providerRevision)
    if (backendProcess.running) return true
    const sources = Array.isArray(providerOverrides)
      && providerOverrides.length > 0
        ? providerOverrides : [claudeLoader.item, codexLoader.item,
          openCodeProvider]
    for (let index = 0; index < sources.length; index++) {
      if (sources[index] && sources[index].refreshing === true) return true
    }
    return false
  }

  function copyObject(value) {
    const source = value && typeof value === "object"
      && !Array.isArray(value) ? value : ({})
    const result = ({})
    for (const key in source) result[key] = source[key]
    return result
  }

  function mergeSettings(aliasSettings, localSettings) {
    const result = copyObject(aliasSettings)
    const local = copyObject(localSettings)
    const providers = copyObject(result.providers)
    const localProviders = copyObject(local.providers)
    for (const id in localProviders) {
      const mergedProvider = copyObject(providers[id])
      const localProvider = copyObject(localProviders[id])
      for (const key in localProvider) mergedProvider[key] = localProvider[key]
      providers[id] = mergedProvider
    }
    if (Object.keys(providers).length > 0) result.providers = providers
    for (const key in local) {
      if (key !== "providers") result[key] = local[key]
    }
    return result
  }

  function configuredEntrySettings(id) {
    const config = shell && "shellConfig" in shell
      ? shell.shellConfig : null
    const layout = config && config.bar && config.bar.layout
      ? config.bar.layout : null
    if (!layout || typeof layout !== "object") return ({})
    const regions = ["left", "center", "right"]
    for (let regionIndex = 0; regionIndex < regions.length; regionIndex++) {
      const entries = Array.isArray(layout[regions[regionIndex]])
        ? layout[regions[regionIndex]] : []
      for (let index = 0; index < entries.length; index++) {
        const entry = entries[index]
        const entryId = typeof entry === "string"
          ? entry : entry && typeof entry === "object"
            ? String(entry.id || "") : ""
        if (entryId !== String(id || "")
            || !entry || typeof entry !== "object") continue
        const result = copyObject(entry)
        delete result.id
        delete result.shibumiModule
        return result
      }
    }
    return ({})
  }

  function standardWidgetSource(id) {
    const registry = shell && "pluginRegistry" in shell
      ? shell.pluginRegistry : null
    const pluginManifest = registry && registry.installedPlugins
      ? registry.installedPlugins[String(id || "")] : null
    return registry && typeof registry.entryPointUrl === "function"
      ? String(registry.entryPointUrl(
          pluginManifest, "barWidget") || "") : ""
  }

  function providerUrl(fileName) {
    const source = String(modelUsageSource || "")
    const slash = source.lastIndexOf("/")
    if (slash < 0) return ""
    return source.slice(0, slash + 1) + "providers/" + fileName
  }

  property var presentationWidgets: []
  function registerPresentation(widget) {
    if (widget && presentationWidgets.indexOf(widget) < 0)
      presentationWidgets = presentationWidgets.concat([widget])
  }
  function releasePresentation(widget) {
    presentationWidgets = presentationWidgets.filter(item => item !== widget)
  }

  // The process-wide bar handoff gate drains the stock endpoint first.
  IpcHandler {
    enabled: root.presentationWidgets.length > 0 && SuiteRuntime.Runtime.visibilityIpcArmed
      && SuiteRuntime.Runtime.visibilityBarOwner !== null
      && suiteShell.serviceFor("hancore.shibumi.ai") === root
    target: "omarchy.agents"
    function open(): void { root.routePanel("summon") }
    function close(): void { root.routePanel("hide") }
    function show(): void { root.routePanel("summon") }
    function hide(): void { root.routePanel("hide") }
    function toggle(): void { root.routePanel("toggle") }
    function refresh(): string { root.refreshAll(true); return "ok" }
    function showAgent(id: string, shown: string): string {
      root.setProviderShown(id, shown === "true"); return "ok"
    }
  }

  function routePanel(action) {
    if (suiteShell.scoped) return action === "hide"
      ? suiteShell.hide("hancore.shibumi.ai") : suiteShell[action]("hancore.shibumi.ai", "")
    if (!bar) return false
    const close = action === "hide" || (action === "toggle"
      && typeof bar.isBarWidgetOpen === "function" && bar.isBarWidgetOpen("hancore.shibumi.ai"))
    const method = close ? "hideBarWidget" : "summonBarWidget"
    return typeof bar[method] === "function" && bar[method]("hancore.shibumi.ai")
  }

  function setProviderShown(id, shown) {
    if (!/^[a-z0-9][a-z0-9-]*$/.test(id) || !stateService
        || typeof stateService.setWidgetSetting !== "function") return false
    const providers = copyObject(settings.providers)
    providers[id] = copyObject(providers[id])
    providers[id].enabled = shown
    return stateService.setWidgetSetting("G7", "hancore.shibumi.ai", "providers", providers)
  }

  function providerEnabled(id) {
    const providersSettings = settings && settings.providers
      ? settings.providers : ({})
    const providerSettings = providersSettings[String(id || "")]
    return !providerSettings || providerSettings.enabled !== false
  }

  function cloneModels(value) {
    if (!Array.isArray(value)) return []
    const result = []
    for (let index = 0; index < value.length && index < 16; index++) {
      const entry = value[index]
      if (!entry || typeof entry !== "object") continue
      result.push({
        name: String(entry.name || "").slice(0, 512),
        totalLabel: String(entry.totalLabel || "0").slice(0, 64),
        inputLabel: String(entry.inputLabel || "0").slice(0, 64),
        outputLabel: String(entry.outputLabel || "0").slice(0, 64),
        reasoningLabel: String(entry.reasoningLabel || "0").slice(0, 64),
        cacheReadLabel: String(entry.cacheReadLabel || "0").slice(0, 64),
        cacheWriteLabel: String(entry.cacheWriteLabel || "0").slice(0, 64),
        todayLabel: String(entry.todayLabel || "0").slice(0, 64),
        pct: Math.max(0, Math.min(100, Number(entry.pct) || 0))
      })
    }
    return result
  }

  function agentModels(usage) {
    const rows = Object.keys(usage || {}).map(name => {
      const data = usage[name] || {}, row = { name: name }, fields = {
        input: "inputTokens", output: "outputTokens", cacheRead: "cacheReadInputTokens", cacheWrite: "cacheCreationInputTokens" }
      let total = 0
      for (const key in fields) {
        const value = AgentUsageModel.nonNegativeNumber(data[fields[key]])
        total += value; row[key + "Label"] = formatTokens(value)
      }
      return Object.assign(row, { total: total, totalLabel: formatTokens(total) })
    }).filter(row => row.total > 0).sort((a, b) => b.total - a.total).slice(0, 16)
    return rows.map(row => Object.assign(row, { pct: row.total / rows[0].total * 100 }))
  }

  function limitWindows(provider) {
    if (!provider) return []
    const limits = provider.limits || [
      { label: provider.rateLimitLabel || "Primary", percent: provider.rateLimitPercent, resetsAt: provider.rateLimitResetAt },
      { label: provider.secondaryRateLimitLabel || "Secondary", percent: provider.secondaryRateLimitPercent, resetsAt: provider.secondaryRateLimitResetAt }]
    return limits.slice(0, 6).map(limit => Object.assign({}, limit, {
      title: limit.title || String(limit.label).replace(/\s*\(.*\)\s*/, "").trim(),
      percent: displayPercent(provider, limit.percent)
    })).filter(limit => limit.percent >= 0)
  }

  function bindingWindow(provider) {
    const windows = limitWindows(provider)
    const scoped = title => String(title || "").match(/^(.+) (Session|Weekly|Monthly)$/)
    const base = windows.filter(limit => !scoped(limit.title))
    const orphans = windows.filter(limit => {
      const part = scoped(limit.title)
      return part && !base.some(other => other.title === part[2])
    })
    return base.concat(orphans).reduce((best, limit) => !best || limit.percent > best.percent ? limit : best, null)
  }

  function agentRecordFresh(record, nowMs) {
    if (!record || String(record.backend || "") !== "omarchy.agents")
      return true
    const currentMs = isFinite(Number(nowMs)) ? Number(nowMs) : Date.now()
    const updatedAtMs = Number(record.updatedAtMs)
    const expiresAtMs = Number(record.expiresAtMs)
    return isFinite(updatedAtMs) && isFinite(expiresAtMs)
      && updatedAtMs <= currentMs && expiresAtMs >= currentMs
  }

  function providerSnapshot(provider, nowMs) {
    const currentMs = isFinite(Number(nowMs)) ? Number(nowMs) : Date.now()
    if (!provider || !agentRecordFresh(provider, currentMs)) return null
    const id = String(provider.providerId || "")
    if (!id || !providerEnabled(id)) return null
    return {
      providerId: id,
      providerName: String(provider.providerName || id).slice(0, 512),
      ready: provider.ready !== undefined ? provider.ready === true : true,
      fresh: String(provider.backend || "") !== "omarchy.agents"
        || currentMs - Number(provider.updatedAtMs) <= 2 * agentsRefreshInterval,
      rateLimitPercent: Number(provider.rateLimitPercent) >= 0
        ? Number(provider.rateLimitPercent) : -1,
      rateLimitLabel: String(provider.rateLimitLabel || "").slice(0, 512),
      rateLimitResetAt: String(provider.rateLimitResetAt || "").slice(0, 512),
      secondaryRateLimitPercent:
        Number(provider.secondaryRateLimitPercent) >= 0
          ? Number(provider.secondaryRateLimitPercent) : -1,
      secondaryRateLimitLabel:
        String(provider.secondaryRateLimitLabel || "").slice(0, 512),
      secondaryRateLimitResetAt:
        String(provider.secondaryRateLimitResetAt || "").slice(0, 512),
      todayTotalTokens: Math.max(0, Number(provider.todayTotalTokens) || 0),
      todayPrompts: Math.max(0, Number(provider.todayPrompts) || 0),
      todaySessions: Math.max(0, Number(provider.todaySessions) || 0),
      windowTokens: Math.max(0, Number(provider.windowTokens) || 0),
      hourlyTokens: Math.max(0, Number(provider.hourlyTokens) || 0),
      limits: provider.limits,
      accounts: provider.accounts || [],
      recentDays: provider.recentDays || [],
      models: cloneModels(provider.backend === "omarchy.agents" ? agentModels(provider.modelUsage) : provider.models),
      tierLabel: String(provider.tierLabel || "").slice(0, 512),
      usageStatusText: String(provider.usageStatusText || "").slice(0, 512),
      authHelpText: String(provider.authHelpText || "").slice(0, 512),
      latestModel: String(provider.latestModel || "").slice(0, 512),
      refreshing: provider.refreshing === true,
      backend: String(provider.backend || "")
    }
  }

  function appendProviderSnapshot(target, provider) {
    const snapshot = providerSnapshot(provider)
    if (snapshot) target.push(snapshot)
  }

  function appendProviderSnapshots(target, source) {
    for (let index = 0; index < source.length; index++)
      appendProviderSnapshot(target, source[index])
  }

  function providerFor(id) {
    const target = String(id || "")
    for (let index = 0; index < providers.length; index++) {
      if (String(providers[index].providerId || "") === target)
        return providers[index]
    }
    return null
  }

  function resolveTool(preferred) {
    const requested = String(preferred || "")
    if (providerFor(requested)) return requested
    return providers.length ? providers[0].providerId : ""
  }

  function orderProviders(source) {
    return source.sort((a, b) => {
      const first = a.providerId, second = b.providerId
      if (first === "opencode") return 1
      if (second === "opencode") return -1
      return first < second ? -1 : first > second ? 1 : 0
    })
  }

  function selectTool(id) {
    const target = String(id || "")
    if (!providerFor(target) || !stateService
        || typeof stateService.setWidgetSetting !== "function") return false
    return stateService.setWidgetSetting(
      "G7", "hancore.shibumi.ai", "aiTool", target)
  }

  function cycleTool(direction) {
    if (providers.length < 2) return false
    let index = 0
    for (let current = 0; current < providers.length; current++) {
      if (String(providers[current].providerId || "") === selectedTool) {
        index = current
        break
      }
    }
    const step = Number(direction) < 0 ? -1 : 1
    const next = providers[(index + step + providers.length) % providers.length]
    return selectTool(next.providerId)
  }

  function refreshSources(sources, force) {
    for (let index = 0; index < sources.length; index++) {
      const provider = sources[index]
      if (provider && typeof provider.refresh === "function")
        provider.refresh(force === true)
    }
  }

  function refreshAll(force) {
    if (Array.isArray(providerOverrides) && providerOverrides.length > 0) {
      refreshSources(providerOverrides, force)
      return
    }
    if (agentsBackendActive) requestAgentsUpdate(force === true)
    else refreshSources([claudeLoader.item, codexLoader.item], force)
    if (openCodeProvider.enabled) openCodeProvider.refresh(force === true)
  }

  function usagePercent(provider) {
    if (!provider || provider.ready === false) return -1
    const headline = bindingWindow(provider)
    return headline ? Math.round(headline.percent) : -1
  }

  function providerHasCurrentData(provider) {
    if (!provider) return false
    return Number(provider.rateLimitPercent) >= 0
      || Number(provider.secondaryRateLimitPercent) >= 0
      || Number(provider.todayTotalTokens) > 0
      || Number(provider.todayPrompts) > 0
      || Number(provider.todaySessions) > 0
      || Number(provider.windowTokens) > 0
      || Number(provider.hourlyTokens) > 0
      || (provider.backend !== "omarchy.agents" && Array.isArray(provider.models) && provider.models.length > 0)
      || String(provider.latestModel || "") !== ""
  }

  function providerCurrentDataMessage(provider) {
    if (!provider || providerHasCurrentData(provider)) return ""
    const authHelp = String(provider.authHelpText || "").trim()
    return authHelp || "No current usage or limit data."
  }

  function providerStatusText(provider) {
    if (!provider || provider.ready === false || provider.fresh === false) return "stale"
    if (String(provider.providerId || "") === "codex"
        && Number(provider.rateLimitPercent) < 0
        && Number(provider.secondaryRateLimitPercent) < 0)
      return "partial"
    return "live"
  }

  function displayPercent(provider, value) {
    const number = Number(value)
    if (!isFinite(number) || number < 0) return -1
    if (number <= 1 && (!provider || provider.providerId !== "opencode"))
      return Math.min(100, number * 100)
    return Math.min(100, number)
  }

  function displayTierLabel(value) {
    const label = String(value || "")
    if (label.toLowerCase() === "prolite") return "Pro Lite"
    return label
  }

  function resetText(_provider, timestamp, nowMs) {
    if (!timestamp) return ""
    const reset = new Date(timestamp)
    const diffMs = reset.getTime() - (nowMs === undefined ? Date.now() : nowMs)
    if (!isFinite(diffMs)) return ""
    if (diffMs <= 0) return "now"
    const hours = Math.floor(diffMs / 3600000)
    const mins = Math.floor((diffMs % 3600000) / 60000)
    if (hours > 24) return Math.floor(hours / 24) + "d " + (hours % 24) + "h"
    if (hours > 0) return hours + "h " + mins + "m"
    return mins + "m"
  }

  function providerReportsFiveHour(provider) {
    if (!provider) return false
    const labels = [provider.rateLimitLabel, provider.secondaryRateLimitLabel]
    for (let index = 0; index < labels.length; index++) {
      const label = String(labels[index] || "").toLowerCase()
      if (label.indexOf("5h") >= 0
          || (label.indexOf("5") >= 0 && label.indexOf("hour") >= 0))
        return true
    }
    return false
  }

  function tooltipText() {
    const provider = selectedProvider
    if (!provider) return "No AI usage providers detected"
    const heading = String(provider.providerName || provider.providerId || "AI")
      + " · " + providerStatusText(provider)
    const limit = bindingWindow(provider)
    if (!limit && provider.usageStatusText)
      return heading + "\n" + String(provider.usageStatusText)
    if (provider.ready === false) return heading
    if (!limit) return heading + "\nLimits: Unavailable"
    const reset = resetText(provider, limit.resetsAt)
    return heading + "\n" + limit.title + ": " + Math.round(limit.percent) + "%"
      + (reset ? " · resets in " + reset : "")
  }

  function formatTokens(value) {
    const count = Math.max(0, Number(value) || 0)
    if (count >= 1000000000) return (count / 1000000000).toFixed(1) + "B"
    if (count >= 1000000) return (count / 1000000).toFixed(1) + "M"
    if (count >= 1000) return (count / 1000).toFixed(1) + "K"
    return String(Math.round(count))
  }

  function applyDetection(raw) {
    try {
      const result = JSON.parse(String(raw || "{}"))
      claudeAvailable = result.claude === true
      codexAvailable = result.codex === true
      openCodeAvailable = result.opencode === true
      detectionReady = true
      providerRevision++
    } catch (_error) {
      claudeAvailable = false
      codexAvailable = false
      openCodeAvailable = false
      detectionReady = true
      providerRevision++
    }
  }

  function applyAgentRecord(expectedId, raw, nowMs) {
    if (expectedId === "opencode") return
    const record = AgentUsageModel.parseRecord(raw, expectedId, nowMs, updatedAtMs => {
      if (startupDiscoveryPending) cachedDiscoveryAtMs = Math.max(cachedDiscoveryAtMs, updatedAtMs)
    })
    agentRecords[expectedId] = record
    providerRevision++
    if (expectedId === accountProvider && waitingForRecord) checkAccountResult()
  }

  function expireAgentRecords(nowMs) {
    const currentMs = isFinite(Number(nowMs)) ? Number(nowMs) : Date.now()
    let changed = false
    for (const id of Object.keys(agentRecords)) {
      if (agentRecords[id] && !agentRecordFresh(agentRecords[id], currentMs)) {
        delete agentRecords[id]
        changed = true
      }
    }
    // Recheck status by age even before the record's admission expires.
    if (changed || Object.keys(agentRecords).length) providerRevision++
    return changed
  }

  function clearAgentRecord(expectedId) {
    delete agentRecords[expectedId]
    providerRevision++
  }

  function legacyDetectionCommand() {
    return ["bash", "-c", [
      "home=${HOME:?}",
      "claude=false",
      "codex=false",
      "opencode=false",
      "[[ -s \"$home/.claude/.credentials.json\" || -s \"$home/.claude/stats-cache.json\" || -s \"$home/.claude/history.jsonl\" ]] && claude=true",
      "[[ -d \"$home/.codex/sessions\" || -s \"$home/.codex/auth.json\" ]] && codex=true",
      "[[ -s \"$home/.local/share/opencode/opencode.db\" ]] && opencode=true",
      "printf '{\"claude\":%s,\"codex\":%s,\"opencode\":%s}\\n' \"$claude\" \"$codex\" \"$opencode\""
    ].join("; ")]
  }

  function agentsUpdateCommand(force, discovery) {
    const command = [agentsUpdateScript, String(omarchyPath || "")]
    // Omarchy discovers collectors; Shibumi owns OpenCode independently.
    if (force === true) command.push("--force")
    command.push("--except", "opencode")
    for (const id of Object.keys(settings.providers || {})) {
      if (id !== "opencode" && !providerEnabled(id)) command.push("--except", id)
    }
    if (force !== true && discovery === false) command.push(...tabProviderIds)
    return command
  }

  property var accountCommands: null
  property bool accountChecked: false
  property string accountErrorFor: ""
  property string accountProvider: ""
  readonly property bool accountBusy: accountProvider !== ""
  property string accountKind: ""
  property string accountTarget: ""
  property bool waitingForRecord: false

  function finishAccount(failed) {
    accountDeadline.stop()
    if (failed) accountErrorFor = accountProvider
    waitingForRecord = false
    accountTarget = ""
    accountKind = ""
    accountProvider = ""
  }

  function checkAccountResult() {
    const accounts = agentRecords[accountProvider]?.accounts
    if (!accounts) return
    const match = accounts.find(a => a.id === accountTarget)
    if (accountKind === "use" ? match?.active : !match) finishAccount(false)
  }

  readonly property Timer accountDeadline: Timer {
    // Bound the UI wait, not the command moving login files. A successful
    // command may outpace the collector; a late record is not a failure.
    interval: root.waitingForRecord ? 45000 : 10000
    onTriggered: root.finishAccount(!root.waitingForRecord)
  }

  function supportsAccounts(provider) {
    return serviceActive && runtimeProbesEnabled && agentsBackendActive && !!provider
      && provider.backend === "omarchy.agents" && ["claude", "codex", "grok"].includes(provider.providerId)
  }

  function accountAction(kind, providerId, target) {
    const provider = providerFor(providerId)
    if (!accountCommands || !supportsAccounts(provider) || accountProcess.running || accountBusy) return false
    const accounts = provider.accounts
    let argv
    if (kind === "add") {
      const label = String(target || "").trim()
      if (!!accounts.length !== !!label || label.length > 64 || /[\x00-\x1f]/.test(label)) return false
      // The launcher joins its arguments into a bash program. Quote the
      // label as one literal word; the provider is from the allowlist above.
      argv = [accountCommands.terminal, accountCommands.add + " " + providerId
        + (label ? " '" + label.replace(/'/g, "'\\''") + "'" : "")]
    } else {
      const matches = accounts.filter(a => a.id === target)
      if (!target || matches.length !== 1 || matches[0].active) return false
      if (kind === "use") argv = [accountCommands.use, providerId, target]
      else if (kind === "remove") argv = [accountCommands.remove, "--yes", "--agent", providerId, target]
      else return false
    }
    accountErrorFor = ""
    const command = ["bash", "-c", 'exec "$@" >/dev/null 2>&1', "account", ...argv]
    if (kind === "add") {
      // The launcher becomes the interactive terminal, not a short-lived helper.
      Quickshell.execDetached(command)
      return true
    }
    accountProvider = providerId
    accountKind = kind
    accountTarget = target
    accountDeadline.restart()
    accountProcess.command = command
    accountProcess.running = true
    return true
  }

  Process {
    id: accountProcess
    stdout: StdioCollector { id: accountProbe }
    onExited: function(code, status) {
      if (!root.accountBusy) {
        if (root.accountChecked) return
        root.accountChecked = true
        const names = accountProbe.text.trim().split("\n")
        if (code === 0 && status === 0 && names.length === 4)
          root.accountCommands = {use: names[0], remove: names[1], add: names[2], terminal: names[3]}
        return
      }
      if (code !== 0 || status !== 0) {
        root.finishAccount(true)
        return
      }
      // FileView may see the write before exit or after the host's
      // background updater finishes. An unrelated refresh isn't success.
      root.waitingForRecord = true
      accountDeadline.restart()
      root.checkAccountResult()
    }
  }

  function panelOpened() {
    if (!accountChecked && !accountProcess.running && providers.some(p => supportsAccounts(p))) {
      // Publish only fixed command names, never shell text from PATH.
      accountProcess.command = ["bash", "-c", [
        "if command -v omarchy-agent-account-use >/dev/null; then echo omarchy-agent-account-use; else exit 1; fi",
        "if command -v omarchy-agent-account-remove >/dev/null; then echo omarchy-agent-account-remove; else exit 1; fi",
        "if command -v omarchy-agent-account-add >/dev/null; then echo omarchy-agent-account-add; else exit 1; fi",
        "if command -v omarchy-launch-floating-terminal-with-presentation >/dev/null; then echo omarchy-launch-floating-terminal-with-presentation; else exit 1; fi"
      ].join("\n")]
      accountProcess.running = true
    }
    if (!agentsBackendActive || !runtimeProbesEnabled || !serviceActive
        || tabProviderIds.length === 0 || pendingBackendRefresh
        || backendProcess.running || backendProcessKind !== "") return false
    const command = agentsUpdateCommand(false, false)
    command.splice(2, 0, "--limits-only")
    // Suppress the discovery fallback on failure, even though this run only refreshes limits.
    runningBackendDiscovery = true
    return startBackendProcess("agents-update", command)
  }

  function requestPeriodicBackend() {
    return requestCurrentBackend(false, lastDiscoveryStartedAtMs > 0
      && Date.now() - lastDiscoveryStartedAtMs >= agentsDiscoveryInterval)
  }

  function startBackendProcess(kind, command) {
    if (!runtimeProbesEnabled || !serviceActive
        || backendProcess.running || backendProcessKind !== "") return false
    backendProcessKind = kind
    runningSettingsGeneration = providerSettingsGeneration
    backendOutput = ""
    backendError = ""
    backendProcess.command = command
    backendProcess.running = true
    providerRevision++
    return true
  }

  function requestLegacyDetection() {
    if (agentsBackendActive || !runtimeProbesEnabled
        || !serviceActive) return false
    if (backendProcess.running || backendProcessKind !== "") {
      pendingBackendRefresh = true
      return true
    }
    return startBackendProcess("legacy-detection", legacyDetectionCommand())
  }

  function requestAgentsUpdate(force, discovery) {
    if (!agentsBackendActive || !runtimeProbesEnabled
        || !serviceActive) return false
    const discover = force === true || discovery !== false || tabProviderIds.length === 0
    if (backendProcess.running || backendProcessKind !== "") {
      pendingBackendRefresh = true
      pendingBackendForce = pendingBackendForce || force === true
      pendingBackendDiscovery = pendingBackendDiscovery || discover
      return true
    }
    runningBackendDiscovery = discover
    const started = startBackendProcess("agents-update", agentsUpdateCommand(force, discover))
    if (started) startupRefreshPending = false
    if (started && discover) lastDiscoveryStartedAtMs = Date.now()
    return started
  }

  function requestCurrentBackend(force, discovery) {
    if (!runtimeProbesEnabled || !serviceActive || !anyProviderEnabled)
      return false
    return agentsBackendActive
      ? requestAgentsUpdate(force === true, discovery) : requestLegacyDetection()
  }

  function reconcileBackendLifecycle(force) {
    const defer = startupRefreshPending || (agentsBackendActive && startupDiscoveryPending)
    providerSettingsGeneration++
    pendingBackendRefresh = false
    pendingBackendForce = false
    pendingBackendDiscovery = false
    if (!runtimeProbesEnabled || !serviceActive || !anyProviderEnabled) {
      if (backendProcess.running) backendProcess.running = false
    } else if (backendProcess.running || backendProcessKind !== "") {
      pendingBackendRefresh = !defer
      pendingBackendForce = force === true
      pendingBackendDiscovery = true
      if (backendProcess.running) backendProcess.running = false
    } else if (!defer) {
      requestCurrentBackend(force === true)
    }
    providerRevision++
  }

  function applyBackendOutput(raw) {
    backendOutput = String(raw || "")
    if (backendProcessKind === "legacy-detection") {
      applyDetection(backendOutput)
    } else if (backendProcessKind === "agents-update") {
      try {
        const detection = JSON.parse(backendOutput.split("\n")[0])
        openCodeAvailable = detection.opencode === true
      } catch (_error) {
        openCodeAvailable = false
      }
    }
  }

  function finishBackendProcess(exitCode) {
    const completedKind = backendProcessKind
    const error = backendError
    backendProcessKind = ""
    if (completedKind === "agents-update") {
      if (Number(exitCode) === 66) {
        agentsBackendUnavailable = true
      } else {
        if (Number(exitCode) !== 0 && !runningBackendDiscovery) {
          pendingBackendRefresh = true
          pendingBackendDiscovery = true
        }
        rescanAgents()
      }
      if (Number(exitCode) !== 0 && Number(exitCode) !== 66 && error !== "")
        console.warn("Shibumi AI agents update failed:", error.slice(0, 512))
    }
    providerRevision++
    if (agentsBackendActive && startupDiscoveryPending && runningSettingsGeneration !== providerSettingsGeneration
        && !pendingBackendForce) pendingBackendRefresh = false
    if (pendingBackendRefresh) {
      const force = pendingBackendForce, discovery = pendingBackendDiscovery
      pendingBackendRefresh = false
      pendingBackendForce = false
      pendingBackendDiscovery = false
      if (agentsBackendActive) requestAgentsUpdate(force, discovery)
      else requestLegacyDetection()
    }
  }

  Process {
    id: backendProcess
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.applyBackendOutput(text)
    }
    stderr: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.backendError = String(text || "").trim()
    }
    onExited: function(exitCode, _exitStatus) {
      root.finishBackendProcess(exitCode)
    }
  }

  Timer {
    id: agentRecordExpiryTimer
    interval: Math.max(10, root.agentRecordExpiryCheckIntervalMs)
    running: root.serviceActive && root.agentsBackendActive
      && root.nextAgentRecordExpiryAtMs > 0
    repeat: true
    onTriggered: root.expireAgentRecords(Date.now())
  }

  Timer {
    id: startupRefreshTimer
    interval: root.startupRefreshDelayMs
    running: root.providerSettingsReady && root.startupRefreshPending
    repeat: false
    onTriggered: {
      root.startupRefreshPending = false
      const discover = root.tabProviderIds.length === 0
      if (root.requestCurrentBackend(false, discover) && root.agentsBackendActive && discover)
        root.startupDiscoveryPending = false
    }
  }

  Timer {
    id: startupDiscoveryTimer
    interval: root.startupDiscoveryDelayMs
    running: root.providerSettingsReady && root.startupDiscoveryPending
    repeat: false
    onTriggered: {
      root.startupDiscoveryPending = false
      const age = Date.now() - root.cachedDiscoveryAtMs
      if (root.agentsBackendActive && !root.startupProviderEnablementChanged
          && root.cachedDiscoveryAtMs > 0 && age >= 0 && age < root.agentsDiscoveryInterval)
        root.lastDiscoveryStartedAtMs = Math.max(root.lastDiscoveryStartedAtMs, root.cachedDiscoveryAtMs)
      else if (root.agentsBackendActive) root.requestAgentsUpdate(false, true)
    }
  }

  Timer {
    id: backendTimer
    interval: root.agentsBackendActive
      ? root.agentsRefreshInterval : 60 * 1000
    running: root.runtimeProbesEnabled && root.serviceActive
      && root.anyProviderEnabled
    repeat: true
    onTriggered: {
      root.providerRevision++
      root.requestPeriodicBackend()
    }
  }

  function rescanAgents() {
    if (!serviceActive || !agentsBackendActive) return
    if (agentDiscovery.running) { pendingAgentScan = true; return }
    agentDiscovery.running = true
  }

  function reconcileAgentReaders() {
    if (!providerSettingsReady) return
    if (serviceActive && agentsBackendActive) rescanAgents()
    else {
      pendingAgentScan = false
      agentDiscovery.running = false
      agentIds = []
      agentRecords = ({})
    }
  }

  Process {
    id: agentDiscovery
    command: ["find", root.agentsUsageDir, "-maxdepth", "1", "-name", "*.json", "-printf", "%f\n"]
    stdout: StdioCollector {
      onStreamFinished: {
        if (!root.serviceActive || !root.agentsBackendActive) return
        const ids = text.trim().split("\n").filter(name => /^[a-z0-9][a-z0-9._-]*\.json$/.test(name))
          .map(name => name.slice(0, -5)).filter(id => id !== "opencode").sort()
        for (const id of Object.keys(root.agentRecords))
          if (ids.indexOf(id) < 0) delete root.agentRecords[id]
        if (JSON.stringify(ids) !== JSON.stringify(root.agentIds)) root.agentIds = ids
        for (let i = 0; i < agentReaders.count; i++) agentReaders.objectAt(i).reload()
        root.providerRevision++
      }
    }
    onExited: {
      if (root.pendingAgentScan) {
        root.pendingAgentScan = false
        Qt.callLater(root.rescanAgents)
      }
    }
  }

  Instantiator {
    id: agentReaders
    model: root.agentIds
    delegate: FileView {
      required property string modelData
      path: root.serviceActive && root.agentsBackendActive && root.providerEnabled(modelData)
        ? root.agentsUsageDir + "/" + modelData + ".json" : ""
      watchChanges: path !== ""
      printErrors: false
      onLoaded: root.applyAgentRecord(modelData, text())
      onFileChanged: reload()
      onLoadFailed: root.clearAgentRecord(modelData)
    }
  }

  onServiceActiveChanged: reconcileAgentReaders()
  onAgentsBackendActiveChanged: reconcileAgentReaders()
  onAgentsUsageDirChanged: reconcileAgentReaders()

  Loader {
    id: claudeLoader
    active: root.serviceActive && !root.agentsBackendActive
      && root.runtimeProbesEnabled && root.providerEnabled("claude")
      && root.detectionReady && root.claudeAvailable
      && String(root.claudeSource)
    source: active ? root.claudeSource : ""
    onLoaded: {
      if (item) {
        item.providerSettings = root.settings.providers
          && root.settings.providers.claude ? root.settings.providers.claude : ({})
        item.enabled = true
      }
      root.providerRevision++
    }
    onItemChanged: root.providerRevision++
  }

  Loader {
    id: codexLoader
    active: root.serviceActive && !root.agentsBackendActive
      && root.runtimeProbesEnabled && root.providerEnabled("codex")
      && root.detectionReady && root.codexAvailable
      && String(root.codexSource)
    source: active ? root.codexSource : ""
    onLoaded: {
      if (item) {
        item.providerSettings = root.settings.providers
          && root.settings.providers.codex ? root.settings.providers.codex : ({})
        item.enabled = true
      }
      root.providerRevision++
    }
    onItemChanged: root.providerRevision++
  }

  OpenCodeProvider {
    id: openCodeProvider
    enabled: root.serviceActive && root.runtimeProbesEnabled
      && root.providerEnabled("opencode") && (root.agentsBackendActive
        ? root.openCodeAvailable : root.detectionReady && root.openCodeAvailable)
    onReadyChanged: root.providerRevision++
  }

  onProviderEnablementSignatureChanged: {
    if (providerSettingsReady) reconcileBackendLifecycle(false)
  }

  Component.onCompleted: {
    providerSettingsReady = true
    reconcileAgentReaders()
    reconcileBackendLifecycle(false)
  }

  Component.onDestruction: {
    agentRecordExpiryTimer.stop()
    startupRefreshTimer.stop()
    startupDiscoveryTimer.stop()
    backendTimer.stop()
    agentDiscovery.running = false
    if (backendProcess.running) backendProcess.running = false
  }
}
