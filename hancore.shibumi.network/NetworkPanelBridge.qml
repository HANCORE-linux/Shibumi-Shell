pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import "../hancore.shibumi.state/runtime" as SuiteRuntime

// Process-wide compatibility route for the documented Omarchy Network IPC
// target. It owns no host panel/backend and forwards presentation requests to
// the focused output-local Shibumi widget.
Item {
  id: root

  property var bar: null
  property var networkService: null
  property var presentationOwner: null
  SuiteRuntime.HostShell { id: suiteShell; host: root.networkService && "shell" in root.networkService ? root.networkService.shell : null }
  readonly property var suiteBar: SuiteRuntime.Runtime.visibilityBarOwner

  visible: false
  width: 0
  height: 0

  function focusedPresentationWidget() {
    const host = suiteShell.scoped ? suiteBar : bar
    if (!host || typeof host.findPanelWidget !== "function") return null
    return host.findPanelWidget("hancore.shibumi.network")
      || host.findPanelWidget("omarchy.network")
  }

  function summonNetworkPresentation(mode) {
    if (suiteShell.scoped) {
      if (!suiteShell.summon("hancore.shibumi.network", "")) return false
      if (!mode || mode === "panel") return true
    }
    const owner = focusedPresentationWidget()
    if (!owner) return false
    presentationOwner = owner
    if (typeof owner.openNetworkPresentation === "function")
      return owner.openNetworkPresentation(String(mode || "panel"))
    if (typeof owner.open === "function") {
      owner.open()
      return true
    }
    presentationOwner = null
    return false
  }

  function hideNetworkPresentation() {
    if (suiteShell.scoped) return suiteShell.isPluginOpen("hancore.shibumi.network")
      && suiteShell.hide("hancore.shibumi.network")
    const focused = focusedPresentationWidget()
    const owner = presentationOwner
    presentationOwner = null
    let closed = false
    if (owner && owner.opened === true && typeof owner.close === "function") {
      owner.close()
      closed = true
    }
    if (focused && focused !== owner && focused.opened === true
        && typeof focused.close === "function") {
      focused.close()
      closed = true
    }
    return closed
  }

  IpcHandler {
    enabled: !suiteShell.scoped || (SuiteRuntime.Runtime.visibilityIpcArmed && root.suiteBar !== null
      && suiteShell.serviceFor("hancore.shibumi.network") === root.networkService
      && (root.suiteBar.panelWidgets("hancore.shibumi.network").length > 0
        || root.suiteBar.panelWidgets("omarchy.network").length === 0))
    target: SuiteRuntime.HostContract.ipcTargets.network

    function open(): void { root.summonNetworkPresentation("panel") }
    function show(): void { root.summonNetworkPresentation("panel") }
    function close(): void { root.hideNetworkPresentation() }
    function hide(): void { root.hideNetworkPresentation() }
    function toggle(): void {
      if (suiteShell.scoped) { suiteShell.toggle("hancore.shibumi.network", ""); return }
      const owner = root.focusedPresentationWidget()
      if (owner && owner.opened === true) root.hideNetworkPresentation()
      else root.summonNetworkPresentation("panel")
    }
    function toggleNetwork(): void {
      if (root.networkService
          && typeof root.networkService.toggleWifi === "function")
        root.networkService.toggleWifi()
    }
    function showQr(): void { root.summonNetworkPresentation("qr") }
    function speedTest(): void { root.summonNetworkPresentation("speed") }
  }

  Connections {
    target: root.presentationOwner
    ignoreUnknownSignals: true
    function onOpenedChanged() {
      if (root.presentationOwner
          && root.presentationOwner.opened !== true)
        root.presentationOwner = null
    }
  }

  Component.onDestruction: hideNetworkPresentation()
}
