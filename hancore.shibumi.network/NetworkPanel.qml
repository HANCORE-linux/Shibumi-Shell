pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import qs.Commons as Commons
import qs.Ui as Ui
import "../hancore.shibumi.state/lib/presentation" as Presentation

ShibumiPanel {
  id: panel

  required property var ownerWidget
  required property var networkService

  property bool savedOnly: false
  property bool speedDetailsVisible: false
  property real speedPing: -1
  readonly property var shareable: connectedShareableNetwork()
  property string passwordKey: ""
  property string passwordText: ""
  property string identityText: ""
  property string serverDomainText: ""
  property var credentialDisplayNetworks: []
  property string credentialSsid: ""
  property var credentialSecurity: null
  property string credentialError: ""
  onPasswordTextChanged: credentialError = ""
  onIdentityTextChanged: credentialError = ""
  onServerDomainTextChanged: credentialError = ""
  property Item credentialEditor: null
  property Item actionFocusItem: null
  property string pendingForgetKey: ""
  property int cursorIndex: -1
  readonly property bool wifiControlsVisible: networkService
    && networkService.wifiAvailable === true
  readonly property var displayNetworks: filteredNetworks()
  readonly property var presentedNetworks: passwordKey !== ""
    ? credentialDisplayNetworks : displayNetworks
  readonly property int savedCount: {
    let count = 0
    const rows = networkService ? networkService.networks : []
    for (let i = 0; i < rows.length; i++) {
      if (rows[i] && rows[i].listKind === "saved") count++
    }
    return count
  }

  owner: ownerWidget
  open: ownerWidget.opened && networkService && networkService.ready
  focusTarget: keyCatcher
  contentWidth: fittedContentWidth(Commons.Style.space(380))
  contentHeight: fittedContentHeight(contentColumn.implicitHeight,
    Commons.Style.space(680))

  function filteredNetworks() {
    const result = []
    if (!wifiControlsVisible) return result
    const rows = networkService ? networkService.networks : []
    for (let i = 0; i < rows.length; i++) {
      const row = rows[i]
      if (!row) continue
      if (savedOnly ? row.listKind === "saved"
          : row.listKind === "available" && row.visible !== false)
        result.push(row)
    }
    return result
  }

  function entryKey(entry) { return entry ? String(entry.entryKey || "") : "" }
  function canForget(entry) { return !!entry && entry.canForget === true }
  function actionAccepted(result) {
    return !!result && result.accepted === true
  }

  function signalIcon(value) {
    const signal = Number(value || 0)
    if (signal <= 0) return "\uE1DA"
    if (signal < 22) return "\uEBE4"
    if (signal < 44) return "\uEBD6"
    if (signal < 66) return "\uEBE1"
    return "\uF065"
  }

  function restartRequired() {
    return networkService.processRestartRequired === true
      || networkService.recoveryBlocked === true
      || networkService.livenessPhase === "recovery-blocked"
  }

  function statusText() {
    if (restartRequired())
      return "Restart the shell to restore NetworkManager"
    if (!networkService.backendAvailable) return "NetworkManager unavailable"
    if (wifiControlsVisible && !networkService.wifiEnabled
        && networkService.kind === "disconnected")
      return "Wi-Fi disabled"
    if (networkService.kind === "wifi") return networkService.label || "Wi-Fi connected"
    if (networkService.kind === "ethernet") return ethernetAddress()
    return "Offline"
  }

  function ethernetAddress() {
    const info = networkService.info || ({})
    if (!info.ip) return networkService.label || "Ethernet connected"
    return String(info.ip) + (info.prefix ? "/" + info.prefix : "")
  }

  function statusMeta() {
    const info = networkService.info || ({})
    const fields = []
    if (networkService.kind === "ethernet") fields.push("Ethernet")
    if (info.iface) fields.push(String(info.iface))
    if (networkService.kind !== "ethernet" && info.ip)
      fields.push(String(info.ip) + (info.prefix ? "/" + info.prefix : ""))
    if (networkService.kind === "wifi" && networkService.signalStrength >= 0)
      fields.push(networkService.signalStrength + "%")
    return fields.join(" · ")
  }

  function frequencyText() {
    const raw = String((networkService.info || ({})).freq || "").trim()
    if (!raw) return ""
    return /[a-z]/i.test(raw) ? raw : raw + " MHz"
  }

  function linkSpeedText() {
    const info = networkService.info || ({})
    if (networkService.kind === "wifi") return String(info.bitrate || "").trim()
    const raw = String(info.speed || "").trim()
    if (!raw) return ""
    const speed = Number(raw)
    if (!isFinite(speed) || speed <= 0) return raw
    return speed >= 1000
      ? (speed / 1000).toFixed(speed % 1000 === 0 ? 0 : 1) + " Gbit/s"
      : speed + " Mbit/s"
  }

  function metadata(entry) {
    if (!entry) return ""
    const fields = [String(entry.securityLabel || "Unknown")]
    if (entry.visible !== false) fields.push("Signal " + Math.round(entry.signal || 0) + "%")
    if (entry.known) fields.push("Saved")
    if (entry.profileName) fields.push(String(entry.profileName))
    if (entry.visible === false) fields.push("Not currently visible")
    return fields.join(" · ")
  }

  function clearPassword() {
    const restorePanelFocus = passwordKey !== "" && open
    passwordKey = ""
    passwordText = ""
    identityText = ""
    serverDomainText = ""
    credentialDisplayNetworks = []
    credentialSsid = ""
    credentialSecurity = null
    credentialError = ""
    credentialEditor = null
    if (restorePanelFocus) requestPanelKeyboardFocus(keyCatcher)
  }

  function openPassword(entry) {
    if (restartRequired()) return false
    credentialDisplayNetworks = displayNetworks.slice()
    credentialSsid = String(entry && entry.ssid || "")
    credentialSecurity = entry ? entry.security : null
    credentialError = ""
    passwordKey = entryKey(entry)
    passwordText = ""
    identityText = ""
    serverDomainText = ""
  }

  function currentCredentialRow() {
    let result = null
    let count = 0
    const rows = displayNetworks
    for (let i = 0; i < rows.length; i++) {
      const row = rows[i]
      if (!row || row.visible === false || entryKey(row) !== passwordKey
          || String(row.ssid || "") !== credentialSsid
          || row.security !== credentialSecurity) continue
      result = row
      count++
    }
    return count === 1 ? result : null
  }

  function evaluateCredentialCompletion() {
    if (passwordKey === "") return
    const current = currentCredentialRow()
    if (current && current.connected === true) clearPassword()
  }

  function requestPanelKeyboardFocus(target) {
    if (!open || !target) return
    if (typeof requestKeyboardFocus === "function") {
      requestKeyboardFocus(target)
      return
    }
    Qt.callLater(function() {
      if (panel.open && target) target.forceActiveFocus()
    })
  }

  function registerCredentialEditor(editor) {
    if (!editor) return
    credentialEditor = editor
    requestPanelKeyboardFocus(editor)
  }

  function credentialEditorFocusChanged(editor, active) {
    if (!editor) return
    if (active) {
      credentialEditor = editor
      return
    }
    Qt.callLater(function() {
      if (panel.open && panel.passwordKey !== ""
          && panel.credentialEditor === editor && editor.visible
          && !editor.activeFocus && keyCatcher.activeFocus)
        panel.requestPanelKeyboardFocus(editor)
    })
  }

  function openNetworkSettings() {
    ownerWidget.close()
    if (bar && typeof bar.run === "function")
      bar.run("omarchy-launch-or-focus-tui nmtui")
  }

  function connectedShareableNetwork() {
    const rows = networkService ? networkService.networks : []
    let result = null
    let count = 0
    for (let index = 0; index < rows.length; index++) {
      const row = rows[index]
      if (!row || row.listKind !== "available"
          || row.connected !== true || row.canShare !== true) continue
      result = row
      count++
    }
    return count === 1 ? result : null
  }

  function focusQrAction(direction) {
    if (direction < 0 || !qrButton.visible || !qrButton.enabled) return false
    qrButton.forceActiveFocus()
    return true
  }

  function revealQrAction() {
    if (restartRequired()) return false
    const row = connectedShareableNetwork()
    if (!row) return false
    Qt.callLater(function() { if (panel.open && !panel.passwordKey) panel.focusQrAction(1) })
    return true
  }

  function handleTextKey(text) {
    if (String(text || "").toLowerCase() === "q")
      return revealQrAction()
    return false
  }

  function activateQrButton(entry) {
    if (restartRequired() || !entry || entry.connected !== true
        || entry.canShare !== true) return false
    let gesture = null
    if (entry.securityKind === "psk") {
      if (!networkService
          || typeof networkService.beginQrGesture !== "function"
          || typeof networkService.requestQrSecret !== "function") return false
      gesture = networkService.beginQrGesture(qrDialog, entry)
      if (!gesture || gesture.accepted !== true
          || typeof gesture.gestureToken !== "string"
          || gesture.gestureToken === "") return false
    }
    const opened = qrDialog.openNetwork(entry)
    if (!opened.ok) {
      if (gesture && typeof networkService.cancelQrGesture === "function")
        networkService.cancelQrGesture(qrDialog, gesture.gestureToken)
      return false
    }
    if (opened.code !== "passphrase-required") return opened.code === "ready"
    if (!gesture) {
      qrDialog.rejectSecretRequest("secret-unavailable")
      return true
    }
    const request = networkService.requestQrSecret(
      qrDialog, entry, gesture.gestureToken)
    if (!request || request.accepted !== true
        || typeof request.requestToken !== "string"
        || request.requestToken === "") {
      qrDialog.rejectSecretRequest(request ? request.code : "secret-unavailable")
      return true
    }
    if (!qrDialog.beginSecretRequest(request.requestToken)) {
      if (typeof networkService.cancelQrSecret === "function")
        networkService.cancelQrSecret(qrDialog, request.requestToken)
      qrDialog.rejectSecretRequest("secret-unavailable")
    }
    return true
  }

  function showQrForConnected() { return revealQrAction() }

  function showQr(entry) {
    return entry && entry.connected === true && entry.canShare === true
      ? revealQrAction() : false
  }

  function updateQrNetwork() {
    if (!qrDialog.opened) return
    const row = connectedShareableNetwork()
    if (!row) qrDialog.close()
    else qrDialog.updateNetwork(row)
  }

  function needsCredentials(entry) {
    return !!entry && !entry.known
      && (entry.securityKind === "psk"
        || entry.securityKind === "enterprise")
  }

  function needsNetworkSettings(entry) {
    return !!entry && (entry.entityKind === "catalog"
        && entry.canConnect !== true
      || !entry.known && !needsCredentials(entry)
        && entry.securityKind !== "open"
      || entry.known && entry.entityKind === "network"
        && entry.profileId === "" && entry.canConnect !== true)
  }

  function canRunPrimary(entry) {
    if (!entry || restartRequired()) return false
    if (entry.connected) return entry.canDisconnect === true
    if (needsCredentials(entry)) return entry.securityKind === "enterprise"
      || entry.canConnectWithPsk === true
    if (needsNetworkSettings(entry)) return true
    return entry.canConnect === true
  }

  function runPrimary(entry) {
    if (!canRunPrimary(entry) || networkService.busy || passwordKey) return
    credentialError = ""
    if (entry.connected) {
      const result = networkService.disconnect(entry)
      if (!actionAccepted(result)) credentialError = result?.message || "Network changed. Select it again."
      return
    }
    if (needsCredentials(entry)) {
      openPassword(entry)
      return
    }
    if (needsNetworkSettings(entry)) {
      openNetworkSettings()
      return
    }
    const result = networkService.connect(entry)
    if (!actionAccepted(result))
      credentialError = String(result && result.message
        || "Network changed. Select it again.")
  }

  function submitPassword(entry) {
    entry = currentCredentialRow()
    if (!entry) { credentialError = "Network changed or rejected the credentials."; return false }
    if (restartRequired() || !passwordText
        || networkService.busy) return false
    let result = null
    if (entry.securityKind === "enterprise") {
      if (!identityText || !serverDomainText) return false
      result = networkService.connectEnterprise(
        entry, identityText, passwordText, serverDomainText)
    } else {
      result = networkService.connectWithPassphrase(entry, passwordText)
    }
    if (!actionAccepted(result))
      credentialError = String(result && result.message || "Network changed or rejected the credentials.")
    return actionAccepted(result)
  }

  function requestForget(entry) {
    const key = entryKey(entry)
    if (restartRequired() || !key || !canForget(entry)) return
    credentialError = ""
    if (pendingForgetKey === key) {
      pendingForgetKey = ""
      forgetTimer.stop()
      const result = networkService.forget(entry)
      if (!actionAccepted(result))
        credentialError = String(result && result.message
          || "Saved profile changed. Select it again.")
      return
    }
    pendingForgetKey = key
    forgetTimer.restart()
  }

  function moveCursor(delta) {
    if (displayNetworks.length === 0) {
      cursorIndex = -1
      return
    }
    cursorIndex = Math.max(0, Math.min(displayNetworks.length - 1,
      cursorIndex < 0 ? (delta > 0 ? 0 : displayNetworks.length - 1)
        : cursorIndex + delta))
    revealRow()
  }

  function revealRow() {
    const row = rows.itemAt(cursorIndex)
    if (row) scroller.contentY = Math.max(0, Math.min(row.y,
      Math.max(scroller.contentY, row.y + row.height - scroller.height)))
  }

  function activateCursor() {
    if (cursorIndex < 0 || cursorIndex >= displayNetworks.length) return
    runPrimary(displayNetworks[cursorIndex])
  }

  onSavedOnlyChanged: {
    scroller.contentY = 0
    clearPassword()
    cursorIndex = displayNetworks.length > 0 ? 0 : -1
  }

  onDisplayNetworksChanged: {
    if (cursorIndex >= displayNetworks.length) cursorIndex = displayNetworks.length - 1
    if (displayNetworks.length === 0) cursorIndex = -1
    if (passwordKey !== "")
      Qt.callLater(function() { panel.evaluateCredentialCompletion() })
    if (qrDialog.opened)
      Qt.callLater(function() { panel.updateQrNetwork() })
  }

  onOpenChanged: {
    if (open) {
      speedDetailsVisible = networkService.speedTestRunning
      cursorIndex = displayNetworks.length > 0 ? 0 : -1
    } else {
      if (qrDialog.opened) qrDialog.close()
      savedOnly = false
      scroller.contentY = 0
      pendingForgetKey = ""
      speedDetailsVisible = false
      clearPassword()
      forgetTimer.stop()
    }
  }

  function handleRecoveryBlock() {
    if (!restartRequired()) return
    pendingForgetKey = ""
    forgetTimer.stop()
    clearPassword()
    if (qrDialog.opened) qrDialog.close()
    actionFocusItem = null
    requestPanelKeyboardFocus(keyCatcher)
  }

  property Connections networkConnections: Connections {
    target: panel.networkService

    function onSpeedTestRunningChanged() {
      if (!panel.networkService.speedTestRunning) panel.speedPing = panel.networkService.internetPingLatency
    }
    function onRecoveryBlockedChanged() { panel.handleRecoveryBlock() }
    function onProcessRestartRequiredChanged() { panel.handleRecoveryBlock() }
    function onLivenessPhaseChanged() { panel.handleRecoveryBlock() }

    function onActionKindChanged() {
      if (!panel.networkService || panel.networkService.actionKind !== ""
          || panel.passwordKey === "") return
      Qt.callLater(function() { panel.evaluateCredentialCompletion() })
    }
  }

  property Timer forgetTimer: Timer {
    id: forgetTimer
    interval: 5000
    onTriggered: panel.pendingForgetKey = ""
  }

  Ui.PanelKeyCatcher {
    id: keyCatcher
    anchors.fill: parent
    objectName: "shibumiNetworkPanelKeyCatcher"
    blocked: panel.passwordKey !== "" || panel.actionFocusItem !== null
    onActiveFocusChanged: {
      if (activeFocus && panel.passwordKey !== ""
          && panel.credentialEditor) Qt.callLater(function() {
        if (keyCatcher.activeFocus && panel.open
            && panel.passwordKey !== "" && panel.credentialEditor)
          panel.requestPanelKeyboardFocus(panel.credentialEditor)
      })
    }
    onCloseRequested: panel.ownerWidget.close()
    onTabRequested: function(direction) {
      if (!panel.focusQrAction(direction))
        panel.ownerWidget.switchPanel(direction)
    }
    onMoveRequested: function(_dx, dy) {
      if (dy !== 0) panel.moveCursor(dy)
    }
    onActivateRequested: panel.activateCursor()
    onTextKey: function(text) { panel.handleTextKey(text) }

    Item {
      id: contentColumn
      anchors.fill: parent
      implicitHeight: Math.max(qrDialog.opened ? Commons.Style.space(460) : 0,
        header.height + networks.implicitHeight + footer.height)

      Column {
        id: header
        bottomPadding: Commons.Style.space(5)
        width: parent.width
        spacing: Commons.Style.space(8)

        Presentation.PanelHead {
          id: head
          panel: panel
          title: panel.restartRequired() ? "NetworkManager" : panel.statusText()
          status: panel.restartRequired() ? "Restart the shell to restore" : panel.statusMeta()
          icon: panel.networkService.kind === "ethernet" ? "lan"
            : panel.networkService.kind === "wifi" ? panel.signalIcon(panel.networkService.signalStrength) : "\uE2C1"

          Row {
            spacing: Commons.Style.space(2)
            PanelButton {
              id: qrButton
              objectName: "networkQrAction:" + panel.entryKey(panel.shareable)
              visible: !!panel.shareable
              icon: "qr_code"; label: "QR Code"
              enabled: !panel.networkService.busy && !panel.restartRequired()
              onClicked: panel.activateQrButton(panel.shareable)
            }
            PanelButton {
              id: speedButton
              icon: "speed"; label: "Run speed test"
              enabled: panel.networkService.speedTestReady
                && !panel.networkService.speedTestRunning
                && panel.networkService.kind !== "disconnected"
                && !panel.restartRequired()
              onClicked: { panel.speedDetailsVisible = true; panel.networkService.runSpeedTest(panel.ownerWidget) }
            }

            IconAction {
              visible: panel.wifiControlsVisible
              icon: panel.networkService.scanning ? "sync" : "refresh"
              tooltip: "Rescan Wi-Fi"
              enabled: panel.networkService.wifiAvailable
                && panel.networkService.wifiEnabled
                && !panel.restartRequired()
              onClicked: panel.networkService.refresh(true)
            }
          }
          Ui.ToggleSwitch {
            anchors.verticalCenter: parent.verticalCenter
            visible: panel.wifiControlsVisible
            trackHeight: Commons.Style.space(16)
            rounded: panel.controlRadius > 0; accent: panel.controlAccent; foreground: panel.controlForeground
            checked: panel.networkService.wifiEnabled
            enabled: panel.networkService.backendAvailable && !panel.restartRequired()
            activeFocusOnTab: true; cursorRing: activeFocus; cursorPad: 0; hasCursor: activeFocus
            Accessible.name: "Wi-Fi"; Accessible.role: Accessible.CheckBox; Accessible.checked: checked
            Accessible.onPressAction: if (enabled && !busy) toggled()
            Keys.onSpacePressed: if (!busy) toggled()
            Keys.onReturnPressed: if (!busy) toggled()
            Keys.onEnterPressed: if (!busy) toggled()
            busy: panel.networkService.busy
            onToggled: {
              const result = panel.networkService.toggleWifi()
              panel.credentialError = panel.actionAccepted(result) ? "" : result?.message || "Wi-Fi unavailable"
            }
          }
        }

        Ui.PanelSeparator { width: parent.width }

        Grid {
          width: parent.width
          columns: 2
          columnSpacing: Commons.Style.space(20)
          rowSpacing: Commons.Style.space(4)

          DetailCell {
            width: (contentColumn.width - parent.columnSpacing) / 2
            label: "PING"
            value: panel.networkService.internetPingLatency >= 0
              ? panel.networkService.formatPing(panel.networkService.internetPingLatency)
              : "--"
          }
          DetailCell {
            width: (contentColumn.width - parent.columnSpacing) / 2
            label: "GATEWAY"
            value: String(panel.networkService.info.gateway || "--")
          }
          DetailCell {
            width: (contentColumn.width - parent.columnSpacing) / 2
            label: "DOWN"
            value: panel.networkService.formatRate(panel.networkService.downloadRate)
          }
          DetailCell {
            width: (contentColumn.width - parent.columnSpacing) / 2
            label: "UP"
            value: panel.networkService.formatRate(panel.networkService.uploadRate)
          }
          DetailCell {
            width: (contentColumn.width - parent.columnSpacing) / 2
            visible: panel.frequencyText() !== ""
            label: "FREQ"
            value: panel.frequencyText()
          }
          DetailCell {
            width: (contentColumn.width - parent.columnSpacing) / 2
            visible: panel.linkSpeedText() !== ""
            label: "LINK"
            value: panel.linkSpeedText()
          }
        }

        Rectangle {
          width: parent.width; height: retry.height
          color: panel.controlFillColor; radius: panel.controlRadius
          border.width: panel.controlBorderWidth; border.color: panel.controlBorderColor
          visible: panel.speedDetailsVisible && (panel.networkService.speedTestRunning
            || panel.networkService.speedTestError !== "" || panel.networkService.speedTestDownloadMbps !== "")
          SectionLabel {
            readonly property var service: panel.networkService
            leftPadding: Commons.Style.space(5)
            width: retry.x
            fontSizeMode: Text.HorizontalFit; minimumPixelSize: 8; elide: Text.ElideRight
            anchors.verticalCenter: parent.verticalCenter
            color: panel.controlForeground
            font.letterSpacing: 0
            textFormat: Text.PlainText
            text: service.speedTestError || (service.speedTestRunning ? "Testing " + service.speedTestPhase + "…"
              : "SPEEDTEST  " + service.formatPing(panel.speedPing)
                + "  ↓ " + service.formatSpeed(service.speedTestDownloadMbps)
                + "  ↑ " + service.formatSpeed(service.speedTestUploadMbps))
          }
          IconAction {
            id: retry; anchors.right: dismiss.left
            icon: "refresh"; tooltip: "Retry"; enabled: speedButton.enabled
            onClicked: speedButton.activate()
          }
          IconAction {
            id: dismiss; anchors.right: parent.right
            icon: "close"; tooltip: "Dismiss"
            onClicked: panel.speedDetailsVisible = false
          }
        }

        Ui.PanelSeparator {
          width: parent.width
          visible: panel.wifiControlsVisible
        }

        Row {
          width: parent.width
          spacing: Commons.Style.space(4)
          visible: panel.wifiControlsVisible

          SectionLabel {
            width: parent.width - nearby.width - saved.width - 2 * parent.spacing
            anchors.verticalCenter: parent.verticalCenter
            text: panel.networkService.scanning ? "Scanning..." : "NETWORKS"
          }
          PanelButton {
            id: nearby
            label: "Nearby"
            current: !panel.savedOnly
            enabled: !panel.restartRequired()
            onClicked: {
              panel.savedOnly = false
              panel.networkService.refresh(true)
            }
          }

          PanelButton {
            id: saved
            label: "Saved" + (panel.savedCount > 0 ? " (" + panel.savedCount + ")" : "")
            current: panel.savedOnly
            onClicked: panel.savedOnly = true
          }
        }

        Text {
          width: parent.width; visible: text !== ""; color: panel.controlAccent
          textFormat: Text.PlainText; wrapMode: Text.Wrap
          text: panel.passwordKey ? "" : panel.credentialError || panel.networkService.profileError
        }
      }
      Flickable {
        id: scroller
        y: header.height
        width: parent.width; height: Math.max(0, footer.y - y)
        contentWidth: width; contentHeight: networks.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        interactive: contentHeight > height
        ScrollIndicator.vertical: ScrollIndicator { active: true }
        Column {
          id: networks
          width: parent.width
          spacing: Commons.Style.space(3)
          visible: panel.wifiControlsVisible

          Repeater {
            id: rows
            // Scanner/signal updates replace the service's JS array. Keep the
            // delegate containing an active credential editor alive until the
            // editor closes, while actions still revalidate against live rows.
            model: panel.presentedNetworks

            Ui.CursorSurface {
              id: networkRow
              required property var modelData
              required property int index
              readonly property string key: panel.entryKey(modelData)
              readonly property bool passwordOpen: panel.passwordKey === key
              readonly property bool enterpriseCredentials:
                modelData.securityKind === "enterprise"
              readonly property bool actionRunning:
                panel.networkService.actionSsid === String(modelData.ssid || "")
                && !!modelData.ssid && panel.networkService.busy
              width: contentColumn.width
              height: rowColumn.implicitHeight + Commons.Style.space(4)
              onHeightChanged: if (passwordOpen) Qt.callLater(panel.revealRow)
              radius: panel.controlRadius
              hasCursor: panel.cursorIndex === index
              current: modelData.connected === true
              bordered: passwordOpen || current
              foreground: panel.bar ? panel.bar.foreground : Commons.Color.foreground
              accent: panel.bar ? panel.bar.urgent : Commons.Color.accent

              Column {
                id: rowColumn
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: Commons.Style.space(5)

                Row {
                  width: parent.width
                  height: Commons.Style.space(26)
                  spacing: head.textX - head.slot
                  PanelGlyph {
                    width: head.slot; height: parent.height
                    anchors.verticalCenter: parent.verticalCenter
                    text: networkRow.modelData.visible === false ? "bookmark"
                      : panel.signalIcon(networkRow.modelData.signal)
                    color: panel.bar ? (networkRow.modelData.connected
                      ? panel.bar.urgent : panel.bar.foreground) : Commons.Color.accent
                    opacity: networkRow.modelData.visible === false ? 0.58 : 1
                  }

                  Text {
                    width: parent.width - head.textX - (forgetButton.visible ? forgetButton.width : badges.width) - parent.spacing
                    textFormat: Text.PlainText; maximumLineCount: 1
                    anchors.verticalCenter: parent.verticalCenter
                    text: String(networkRow.modelData.ssid || "Hidden network")
                    color: panel.bar ? panel.bar.foreground : Commons.Color.foreground
                    font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
                    font.pixelSize: Commons.Style.font.body
                    font.weight: networkRow.modelData.connected ? Font.Medium : Font.Normal
                    elide: Text.ElideRight
                    renderType: Text.NativeRendering
                  }

                  Row {
                    id: badges
                    visible: !forgetButton.visible
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Commons.Style.space(4)
                    SectionLabel {
                      anchors.verticalCenter: parent.verticalCenter
                      text: networkRow.actionRunning ? (networkRow.current ? "Disconnecting…" : "Connecting…")
                        : networkRow.modelData.known && !panel.savedOnly && !networkRow.current ? "Saved" : ""
                    }
                    PanelGlyph {
                      visible: networkRow.modelData.securityKind !== "open"
                      width: head.slot; height: head.slot
                      text: "lock"; font.pixelSize: Commons.Style.font.caption; color: panel.controlMutedHigh
                    }
                    PanelGlyph {
                      visible: networkRow.current
                      width: head.slot; height: head.slot
                      text: "check"; color: panel.controlAccent
                    }
                  }
                }
                Presentation.ShibumiPanelToolTip {
                  panel: panel
                  visible: primary.containsMouse && !networkRow.passwordOpen
                  width: Math.min(implicitWidth, networkRow.width)
                  Component.onCompleted: { contentItem.textFormat = Text.PlainText; contentItem.wrapMode = Text.Wrap }
                  text: panel.metadata(networkRow.modelData).replace(/</g, "‹")
                    + (panel.needsNetworkSettings(networkRow.modelData) ? " · Network settings" : "")
                }

                Text {
                  width: parent.width
                  textFormat: Text.PlainText
                  visible: panel.networkService.failureReason !== ""
                    && panel.networkService.failureSsid === networkRow.modelData.ssid
                  text: panel.networkService.failureReason
                  color: panel.bar ? panel.bar.urgent : Commons.Color.accent
                  font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
                  font.pixelSize: Commons.Style.font.caption
                  wrapMode: Text.Wrap
                }

                Loader {
                  x: head.textX; width: parent.width - x
                  active: networkRow.passwordOpen; visible: active
                  sourceComponent: Column {
                    spacing: Commons.Style.space(5)

                  TextField {
                    id: identityField
                    width: parent.width
                    height: Commons.Style.space(30)
                    visible: networkRow.passwordOpen
                      && networkRow.enterpriseCredentials
                    text: panel.identityText
                    placeholderText: "Identity (user@domain)"
                    color: panel.bar ? panel.bar.foreground : Commons.Color.foreground
                    placeholderTextColor: panel.bar ? Qt.rgba(panel.bar.foreground.r,
                      panel.bar.foreground.g, panel.bar.foreground.b, 0.42)
                      : Commons.Color.foreground
                    font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
                    font.pixelSize: Commons.Style.font.body
                    selectByMouse: true
                    onTextChanged: panel.identityText = text
                    onAccepted: serverDomainField.forceActiveFocus()
                    Keys.onEscapePressed: panel.clearPassword()
                    onActiveFocusChanged:
                      panel.credentialEditorFocusChanged(identityField,
                        activeFocus)
                    onVisibleChanged: {
                      if (visible) panel.registerCredentialEditor(identityField)
                      else if (panel.credentialEditor === identityField)
                        panel.credentialEditor = null
                    }
                    Component.onCompleted: if (visible)
                      panel.registerCredentialEditor(identityField)
                    Component.onDestruction: if (panel.credentialEditor === identityField)
                      panel.credentialEditor = null
                    background: Rectangle {
                      radius: panel.controlRadius
                      color: identityField.activeFocus
                        ? panel.controlHoverFillColor : panel.controlFillColor
                      border.width: panel.controlBorderWidth
                      border.color: identityField.activeFocus
                        ? panel.controlHoverBorderColor
                        : panel.controlBorderColor
                    }
                  }

                  TextField {
                    id: serverDomainField
                    width: parent.width
                    height: Commons.Style.space(30)
                    visible: networkRow.passwordOpen
                      && networkRow.enterpriseCredentials
                    text: panel.serverDomainText
                    placeholderText: "Authentication server domain"
                    color: panel.bar
                      ? panel.bar.foreground : Commons.Color.foreground
                    placeholderTextColor: panel.bar ? Qt.rgba(
                      panel.bar.foreground.r, panel.bar.foreground.g,
                      panel.bar.foreground.b, 0.42) : Commons.Color.foreground
                    font.family: panel.bar
                      ? panel.bar.fontFamily : Commons.Style.font.family
                    font.pixelSize: Commons.Style.font.body
                    selectByMouse: true
                    onTextChanged: panel.serverDomainText = text
                    onAccepted: passwordField.forceActiveFocus()
                    Keys.onEscapePressed: panel.clearPassword()
                    onActiveFocusChanged:
                      panel.credentialEditorFocusChanged(serverDomainField,
                        activeFocus)
                    Component.onDestruction:
                      if (panel.credentialEditor === serverDomainField)
                        panel.credentialEditor = null
                    background: Rectangle {
                      radius: panel.controlRadius
                      color: serverDomainField.activeFocus
                        ? panel.controlHoverFillColor : panel.controlFillColor
                      border.width: panel.controlBorderWidth
                      border.color: serverDomainField.activeFocus
                        ? panel.controlHoverBorderColor
                        : panel.controlBorderColor
                    }
                  }

                  Text {
                    width: parent.width
                    visible: panel.credentialError !== ""
                    textFormat: Text.PlainText; text: panel.credentialError
                    color: panel.bar ? panel.bar.urgent : Commons.Color.accent
                    font.family: panel.bar
                      ? panel.bar.fontFamily : Commons.Style.font.family
                    font.pixelSize: Commons.Style.font.caption
                    wrapMode: Text.Wrap
                  }

                  Row {
                    width: parent.width
                    spacing: Commons.Style.space(5)

                    TextField {
                      id: passwordField
                      width: parent.width - connectPassword.width - cancelPassword.width
                        - eye.width - 3 * parent.spacing
                      height: Commons.Style.space(30)
                      visible: networkRow.passwordOpen
                      text: panel.passwordText
                      placeholderText: networkRow.enterpriseCredentials
                        ? "Enterprise password" : "Wi-Fi password"
                      echoMode: eye.current ? TextInput.Normal : TextInput.Password
                      color: panel.bar ? panel.bar.foreground : Commons.Color.foreground
                      placeholderTextColor: panel.bar ? Qt.rgba(panel.bar.foreground.r,
                        panel.bar.foreground.g, panel.bar.foreground.b, 0.42)
                        : Commons.Color.foreground
                      font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
                      font.pixelSize: Commons.Style.font.body
                      selectByMouse: true
                      onTextChanged: panel.passwordText = text
                      onAccepted: panel.submitPassword(networkRow.modelData)
                      Keys.onEscapePressed: panel.clearPassword()
                      onActiveFocusChanged:
                        panel.credentialEditorFocusChanged(passwordField,
                          activeFocus)
                      onVisibleChanged: {
                        if (visible && !networkRow.enterpriseCredentials)
                          panel.registerCredentialEditor(passwordField)
                        else if (!visible
                            && panel.credentialEditor === passwordField)
                          panel.credentialEditor = null
                      }
                      Component.onCompleted: if (visible
                          && !networkRow.enterpriseCredentials)
                        panel.registerCredentialEditor(passwordField)
                      Component.onDestruction: if (panel.credentialEditor === passwordField)
                        panel.credentialEditor = null
                      background: Rectangle {
                        radius: panel.controlRadius
                        color: passwordField.activeFocus
                          ? panel.controlHoverFillColor : panel.controlFillColor
                        border.width: panel.controlBorderWidth
                        border.color: passwordField.activeFocus
                          ? panel.controlHoverBorderColor
                          : panel.controlBorderColor
                      }
                    }

                    PanelButton {
                      id: eye
                      icon: current ? "visibility_off" : "visibility"
                      label: current ? "Hide password" : "Show password"
                      onClicked: current = !current
                    }
                    PanelButton {
                      id: connectPassword
                      icon: "check"
                      label: panel.networkService.busy ? "Wait" : "Connect"
                      enabled: panel.passwordText !== ""
                        && (!networkRow.enterpriseCredentials
                          || panel.identityText !== ""
                            && panel.serverDomainText !== "")
                        && panel.credentialError === ""
                        && !panel.networkService.busy
                        && !panel.restartRequired()
                      onClicked: panel.submitPassword(networkRow.modelData)
                    }

                    PanelButton {
                      id: cancelPassword
                      icon: "close"
                      label: "Cancel"
                      onClicked: panel.clearPassword()
                    }
                  }
                  }
                }
              }

              HoverHandler { id: hover }
              MouseArea {
                id: primary
                objectName: "networkPrimaryAction:" + networkRow.key
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                height: Commons.Style.space(30)
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: if (!panel.passwordKey) panel.cursorIndex = networkRow.index
                onClicked: { panel.cursorIndex = networkRow.index; panel.runPrimary(networkRow.modelData) }
                Accessible.role: Accessible.Button
                Accessible.name: networkRow.modelData.ssid + " · " + panel.metadata(networkRow.modelData)
                Accessible.onPressAction: panel.runPrimary(networkRow.modelData)
              }
              PanelButton {
                id: forgetButton
                anchors.right: parent.right
                visible: panel.canForget(networkRow.modelData)
                  && (hover.hovered || activeFocus || panel.pendingForgetKey === networkRow.key)
                label: panel.pendingForgetKey === networkRow.key ? "Confirm" : "Forget"
                enabled: !panel.networkService.busy && !panel.restartRequired()
                onClicked: panel.requestForget(networkRow.modelData)
              }
            }
          }

          Text {
            width: parent.width
            visible: panel.wifiControlsVisible
              && panel.presentedNetworks.length === 0
            text: panel.savedOnly
              ? (panel.networkService.profilesLoaded
                ? "No saved networks" : "Loading saved networks...")
              : panel.networkService.wifiEnabled
                ? "No networks found" : "Wi-Fi is disabled"
            color: panel.bar ? Qt.rgba(panel.bar.foreground.r,
              panel.bar.foreground.g, panel.bar.foreground.b, 0.58)
              : Commons.Color.foreground
            font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
            font.pixelSize: Commons.Style.font.body
            horizontalAlignment: Text.AlignHCenter
            topPadding: Commons.Style.space(10)
            bottomPadding: Commons.Style.space(10)
          }
        }

      }
      Column {
        id: footer
        width: parent.width; anchors.bottom: parent.bottom
        Ui.PanelSeparator { width: parent.width }
        PanelButton {
          anchors.right: parent.right
          label: "Network settings"
          icon: "settings"; primary: true
          onClicked: panel.openNetworkSettings()
        }
      }
    }
  }

  NetworkQrDialog {
    id: qrDialog
    anchors.fill: parent
    visualTokens: panel.shibumiTokens
    onSecretCancelRequested: function(requestToken) {
      if (panel.networkService
          && typeof panel.networkService.cancelQrSecret === "function")
        panel.networkService.cancelQrSecret(qrDialog, requestToken)
    }
    onDismissed: panel.requestPanelKeyboardFocus(keyCatcher)
    Component.onDestruction: {
      if (secretRequestToken !== "" && panel.networkService
          && typeof panel.networkService.cancelQrSecret === "function")
        panel.networkService.cancelQrSecret(qrDialog, secretRequestToken)
    }
  }

  component SectionLabel: Text {
    color: panel.bar ? Qt.rgba(panel.bar.foreground.r,
      panel.bar.foreground.g, panel.bar.foreground.b, 0.52)
      : Commons.Color.foreground
    font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
    font.pixelSize: Commons.Style.font.caption
    font.letterSpacing: 1
    renderType: Text.NativeRendering
  }

  component DetailCell: Row {
    property string label: ""
    property string value: ""
    spacing: Commons.Style.space(4)

    Text {
      width: Commons.Style.space(58)
      anchors.verticalCenter: parent.verticalCenter
      text: parent.label
      color: panel.bar ? Qt.rgba(panel.bar.foreground.r,
        panel.bar.foreground.g, panel.bar.foreground.b, 0.45)
        : Commons.Color.foreground
      font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
      font.pixelSize: Commons.Style.font.caption
      font.letterSpacing: 0.6
      elide: Text.ElideRight
      renderType: Text.NativeRendering
    }

    Text {
      width: parent.width - x
      horizontalAlignment: Text.AlignRight; textFormat: Text.PlainText
      text: parent.value
      color: panel.bar ? panel.bar.foreground : Commons.Color.foreground
      font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
      font.pixelSize: Commons.Style.font.body
      elide: Text.ElideRight
      renderType: Text.NativeRendering
    }
  }

  component PanelGlyph: Presentation.IconText {
    id: glyph
    barText: true; wholeInk: true; inkAxisItem: glyph
    horizontalAlignment: Text.AlignHCenter
    font.pixelSize: Commons.Style.font.body
  }
  component PanelButton: Rectangle {
    id: button
    property string label: ""
    property string icon: ""
    readonly property bool iconOnly: !!icon && !primary
    implicitWidth: iconOnly ? implicitHeight : caption.implicitWidth + (icon ? head.textX : Commons.Style.space(18))
    property bool current: false
    property bool primary: false
    signal clicked()
    readonly property bool hovered: (buttonMouse.containsMouse || activeFocus)
      && enabled
    readonly property color actionColor: panel.bar
      ? panel.bar.urgent : Commons.Color.accent
    implicitHeight: Commons.Style.space(28)
    radius: panel.controlRadius
    activeFocusOnTab: true

    function activate() {
      if (!button.enabled) return false
      button.clicked()
      return true
    }
    opacity: enabled ? 1 : 0.42
    color: primary ? "transparent"
      : current ? panel.controlActiveFillColor
        : hovered ? panel.controlHoverFillColor : panel.controlFillColor
    border.width: primary ? 0 : panel.controlBorderWidth
    border.color: current || hovered
      ? actionColor : panel.controlBorderColor

    Behavior on color { ColorAnimation { duration: 100 } }
    Behavior on border.color { ColorAnimation { duration: 100 } }

    PanelGlyph {
      width: button.iconOnly ? parent.width : head.slot; height: parent.height
      text: button.icon; color: caption.color
    }
    Presentation.ShibumiPanelToolTip { panel: panel; visible: button.iconOnly && buttonMouse.containsMouse; text: button.label }
    Text {
      id: caption; visible: !button.iconOnly
      anchors.verticalCenter: parent.verticalCenter
      anchors.right: parent.right
      width: button.primary ? implicitWidth : parent.width
      text: button.label
      color: !button.enabled
        ? Qt.rgba(panel.controlForeground.r, panel.controlForeground.g,
          panel.controlForeground.b, 0.35)
        : button.current || button.hovered
          ? button.actionColor : panel.controlForeground
      font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
      font.pixelSize: Commons.Style.font.caption
      font.weight: button.current ? Font.Medium : Font.Normal
      horizontalAlignment: Text.AlignHCenter
      elide: Text.ElideRight
      renderType: Text.NativeRendering
    }

    onActiveFocusChanged: {
      if (activeFocus) panel.actionFocusItem = button
      else if (panel.actionFocusItem === button) panel.actionFocusItem = null
    }
    Component.onDestruction: {
      if (panel.actionFocusItem === button) panel.actionFocusItem = null
    }

    MouseArea {
      id: buttonMouse
      anchors.fill: parent
      hoverEnabled: true
      enabled: button.enabled
      cursorShape: button.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
      onClicked: {
        button.activate()
      }
    }

    Keys.onSpacePressed: function(event) {
      event.accepted = button.activate()
    }
    Keys.onReturnPressed: function(event) {
      event.accepted = button.activate()
    }
    Keys.onEnterPressed: function(event) {
      event.accepted = button.activate()
    }
    Keys.onEscapePressed: function(event) {
      event.accepted = true
      keyCatcher.forceActiveFocus()
    }

    Accessible.role: Accessible.Button
    Accessible.name: button.label
    Accessible.onPressAction: button.activate()
  }

  component IconAction: Ui.CursorSurface {
    id: action
    property string icon: ""
    property string tooltip: ""
    property bool accentAction: false
    signal clicked()
    implicitWidth: Commons.Style.space(28)
    implicitHeight: Commons.Style.space(28)
    radius: panel.controlRadius
    foreground: panel.bar ? panel.bar.foreground : Commons.Color.foreground
    accent: panel.bar ? panel.bar.urgent : Commons.Color.accent

    PanelGlyph {
      anchors.fill: parent
      text: action.icon
      color: !action.enabled
        ? Qt.rgba(action.foreground.r, action.foreground.g, action.foreground.b, 0.3)
        : action.accentAction && panel.bar ? panel.bar.urgent : action.foreground
    }

    MouseArea {
      id: actionMouse
      anchors.fill: parent
      hoverEnabled: true
      enabled: action.enabled
      cursorShape: action.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
      onContainsMouseChanged: action.hasCursor = containsMouse
      onClicked: action.clicked()
    }

    Presentation.ShibumiPanelToolTip {
      panel: panel
      visible: action.tooltip !== "" && actionMouse.containsMouse
      text: action.tooltip
    }
  }
}
