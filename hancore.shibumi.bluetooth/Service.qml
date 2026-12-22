pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import "../hancore.shibumi.state/runtime" as SuiteRuntime

// One process-wide owner for Quattro's Bluetooth and Bluetooth-audio state.
// Screen-local widgets and panels consume this facade without constructing
// additional BlueZ or PipeWire models.
Item {
  id: root

  property var shell: null
  property var manifest: null
  SuiteRuntime.HostShell { id: suiteShell; host: root.shell }
  SuiteRuntime.Provider {
    pluginId: "hancore.shibumi.bluetooth"
    implementationVersion: "0.2.10"
    owner: root
    host: root.shell
    manifest: root.manifest
  }
  property var bar: shell ? shell.bar : null
  property var backendOverride: null
  property var audioRouteOverride: null
  readonly property bool audioServiceLookupAvailable: suiteShell.serviceFor(
    "hancore.shibumi.audio") !== null
  readonly property var audioService: audioServiceLookupAvailable
    ? suiteShell.serviceFor("hancore.shibumi.audio") : null
  readonly property bool audioServiceUsable: audioService !== null
    && audioService.nativeBackendEnabled === true
    && typeof audioService.routeBluetoothDevice === "function"
  property var sessionOwners: []
  property int discoveryRetryInterval: 1000
  property int discoveryRequestTimeoutInterval: 1500

  readonly property bool ready: adapter.ready
  readonly property bool adapterAvailable: adapter.adapterAvailable
  readonly property bool radioEnabled: adapter.powerEnabled
  readonly property bool adapterEnabled: adapter.radioEnabled
  readonly property bool discovering: adapter.discovering
  readonly property var connectedDevices: adapter.connectedDevices
  readonly property var knownDevices: adapter.knownDevices
  readonly property var discoveredDevices: adapter.discoveredDevices
  readonly property var pendingActions: adapter.pendingActions
  readonly property int connectedCount: connectedDevices.length
  readonly property int sessionCount: sessionOwners.length

  visible: false
  width: 0
  height: 0

  function beginSession(owner) {
    if (!owner) return false
    if (sessionOwners.indexOf(owner) < 0)
      sessionOwners = sessionOwners.concat([owner])
    if (sessionOwners.length === 1 && adapterEnabled) adapter.startDiscovery()
    return true
  }

  function endSession(owner) {
    sessionOwners = sessionOwners.filter(item => item !== owner)
    if (sessionOwners.length === 0) adapter.stopDiscovery()
  }

  function restartDiscovery() {
    return sessionOwners.length > 0 && adapter.restartDiscovery()
  }

  function openPanel() {
    if (suiteShell.scoped) return suiteShell.summon("hancore.shibumi.bluetooth", "")
    return bar && typeof bar.summonBarWidget === "function"
      ? bar.summonBarWidget("omarchy.bluetooth") : false
  }

  function closePanel() {
    if (suiteShell.scoped) return suiteShell.hide("hancore.shibumi.bluetooth")
    return bar && typeof bar.hideBarWidget === "function"
      ? bar.hideBarWidget("omarchy.bluetooth") : false
  }

  function togglePanel() {
    if (suiteShell.scoped) return suiteShell.toggle("hancore.shibumi.bluetooth", "")
    return bar && typeof bar.isBarWidgetOpen === "function"
      && bar.isBarWidgetOpen("omarchy.bluetooth")
      ? closePanel() : openPanel()
  }

  function toggleBluetooth() {
    return adapter.toggleBluetooth()
  }
  function routeBluetoothDevice(request) {
    return adapter.requestBluetoothAudioRoute(request)
  }
  function connectDevice(device) { return adapter.connectDevice(device) }
  function disconnectDevice(device) { return adapter.disconnectDevice(device) }
  function forgetDevice(device) { return adapter.forgetDevice(device) }
  function pendingAction(address) { return adapter.pendingAction(address) }
  function deviceLabel(device) { return adapter.deviceLabel(device) }

  onAdapterEnabledChanged: {
    if (!adapterEnabled) adapter.stopDiscovery()
  }

  Component.onDestruction: adapter.stopDiscovery()

  // Preserve Quattro's public contract with one process-wide Shibumi owner.
  IpcHandler {
    enabled: !suiteShell.scoped || (SuiteRuntime.Runtime.visibilityIpcArmed
      && SuiteRuntime.Runtime.visibilityBarOwner !== null
      && suiteShell.serviceFor("hancore.shibumi.bluetooth") === root
      && (SuiteRuntime.Runtime.visibilityBarOwner.panelWidgets("hancore.shibumi.bluetooth").length > 0
        || SuiteRuntime.Runtime.visibilityBarOwner.panelWidgets("omarchy.bluetooth").length === 0))
    target: SuiteRuntime.HostContract.ipcTargets.bluetooth

    function open(): void { root.openPanel() }
    function show(): void { root.openPanel() }
    function toggle(): void { root.togglePanel() }
    function close(): void { root.closePanel() }
    function hide(): void { root.closePanel() }
    function toggleBluetooth(): void { root.toggleBluetooth() }
  }

  BluetoothBackendAdapter {
    id: adapter
    backendOverride: root.backendOverride
    audioRouteOverride: root.audioRouteOverride !== null
      ? root.audioRouteOverride
      : root.backendOverride === null && root.audioServiceUsable
      ? root.audioService : null
    audioRouteHandoffReady: root.audioRouteOverride !== null
      || (root.backendOverride === null
        && (!root.audioServiceLookupAvailable || root.audioServiceUsable))
    discoveryDesired: root.sessionCount > 0
    discoveryRequestTimeoutInterval: root.discoveryRequestTimeoutInterval
  }

  // BlueZ may reject StartDiscovery while an enabled adapter is still
  // settling, and an active scan may end independently. Retry only while a
  // visible Shibumi panel still owns the discovery session.
  Timer {
    id: discoveryRetry
    interval: root.discoveryRetryInterval
    repeat: true
    triggeredOnStart: true
    running: root.sessionCount > 0 && root.adapterAvailable
      && root.adapterEnabled && !root.discovering
    onTriggered: adapter.startDiscovery()
  }
}
