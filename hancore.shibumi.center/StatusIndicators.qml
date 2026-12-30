pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons as Commons
import qs.Ui as Ui
import "../hancore.shibumi.state/lib/presentation" as Presentation

Item {
  id: root

  required property var bar
  required property var statusService
  property color contentColor: bar
    ? bar.urgent : Commons.Color.urgent
  property bool customToneActive: false

  readonly property var stateService: bar && "shell" in bar && bar.shell
    && typeof bar.shell.serviceFor === "function"
    ? bar.shell.serviceFor("hancore.shibumi.state") : null
  readonly property bool hasActive: statusService
    && (statusService.stayAwake || statusService.notificationsSilenced
      || statusService.recording || statusService.voxtypeActive)
  readonly property string idleIconFamily: idleIcon.font.family
  readonly property string dndIconFamily: dndIcon.font.family
  readonly property string recordingIconFamily: recordingIcon.fontFamily
  readonly property string recordingIconGlyph: recordingIcon.text
  readonly property color recordingIconColor: bar?.signPalette && !bar.vertical
    ? bar.signPalette.clearWarning : customToneActive
    ? contentColor
    : stateService && typeof stateService.paletteColor === "function"
      ? stateService.paletteColor("color01")
      : bar ? bar.urgent : Commons.Color.urgent
  readonly property string voxtypeIconFamily: voxtypeIcon.font.family
  readonly property bool trim: !!(bar && bar.visualTokens && bar.visualTokens.inkSpacing)
  readonly property real dndOpticalCenterOffset: trim ? 0 : 1
  function slot(icon) { return trim ? icon.inkWidth : 20 }
  function hitMargin(item) { return trim ? Math.min(0, item.width - 21) / 2 : 0 }
  readonly property int activeCount: (statusService && statusService.stayAwake ? 1 : 0)
    + (statusService && statusService.notificationsSilenced ? 1 : 0)
    + (statusService && statusService.recording ? 1 : 0)
    + (statusService && statusService.voxtypeActive ? 1 : 0)
  // Size the first active indicator even while its holder is still hidden.
  TextMetrics {
    id: timerMetrics
    text: root.trim ? recordingText.text.replace(/\d/g, "0") : recordingText.text
    font.family: recordingText.font.family
    font.pixelSize: recordingText.font.pixelSize * 64
  }
  readonly property real recordingWidth: trim
    ? recordingIcon.tightWidth + bar.visualTokens.contentGap + timerMetrics.tightBoundingRect.width / 64
    : recordingIcon.width
    + recordingText.implicitWidth + Commons.Style.space(5) + 6
  readonly property real activeWidth:
    (statusService && statusService.stayAwake ? slot(idleIcon) : 0)
    + (statusService && statusService.notificationsSilenced ? slot(dndIcon) : 0)
    + (statusService && statusService.recording ? recordingWidth : 0)
    + (statusService && statusService.voxtypeActive ? slot(voxtypeIcon) : 0)
    + Math.max(0, activeCount - 1) * indicatorRow.spacing

  implicitWidth: hasActive ? activeWidth : 0
  implicitHeight: bar ? bar.barSize : Commons.Style.space(35)
  visible: hasActive

  function pad(value) {
    return Number(value) < 10 ? "0" + Number(value) : String(Number(value))
  }

  function elapsedText() {
    const elapsed = statusService ? Number(statusService.recordingElapsed || 0) : 0
    const hours = Math.floor(elapsed / 3600)
    const minutes = Math.floor((elapsed % 3600) / 60)
    const seconds = Math.floor(elapsed % 60)
    return hours > 0
      ? hours + ":" + pad(minutes) + ":" + pad(seconds)
      : pad(minutes) + ":" + pad(seconds)
  }

  function toggleStayAwake() {
    return statusService && typeof statusService.toggleStayAwake === "function"
      ? statusService.toggleStayAwake() : false
  }

  function toggleNotifications() {
    return statusService && typeof statusService.toggleNotifications === "function"
      ? statusService.toggleNotifications() : false
  }

  function stopRecording() {
    return statusService && typeof statusService.stopRecording === "function"
      ? statusService.stopRecording() : false
  }

  function activateVoxtype(button) {
    if (!statusService) return false
    if (button === Qt.RightButton
        && typeof statusService.openVoxtypeConfig === "function")
      return statusService.openVoxtypeConfig()
    if (typeof statusService.openVoxtypeModel === "function")
      return statusService.openVoxtypeModel()
    return false
  }

  Row {
    id: indicatorRow
    anchors.centerIn: parent
    spacing: root.trim ? root.bar.visualTokens.iconGap : Commons.Style.space(8)

    Item {
      id: idleIndicator
      visible: root.statusService && root.statusService.stayAwake
      implicitWidth: visible ? root.slot(idleIcon) : 0
      implicitHeight: root.implicitHeight
      width: implicitWidth
      height: implicitHeight

      Presentation.BarGlyph {
        id: idleIcon
        nativeText: "󰅶"
        anchors.centerIn: parent
        text: "\udb86\uded6"
        color: root.contentColor
        font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
        font.pixelSize: 13
      }

      Ui.WidgetButton {
        anchors.fill: parent
        bar: root.bar
        text: " "
        keepSpace: true
        horizontalMargin: 0
        verticalPadding: 0
        anchors.leftMargin: root.hitMargin(parent)
        anchors.rightMargin: anchors.leftMargin
        tooltipText: "Idle lock disabled"
        onPressed: root.toggleStayAwake()
      }
    }

    Item {
      id: dndIndicator
      visible: root.statusService && root.statusService.notificationsSilenced
      implicitWidth: visible ? root.slot(dndIcon) : 0
      implicitHeight: root.implicitHeight
      width: implicitWidth
      height: implicitHeight

      Presentation.BarGlyph {
        id: dndIcon
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: root.dndOpticalCenterOffset
        text: "\ue7f6"
        color: root.contentColor
        font.pixelSize: 14
      }

      Ui.WidgetButton {
        anchors.fill: parent
        bar: root.bar
        text: " "
        keepSpace: true
        horizontalMargin: 0
        verticalPadding: 0
        anchors.leftMargin: root.hitMargin(parent)
        anchors.rightMargin: anchors.leftMargin
        tooltipText: "Notifications silenced"
        onPressed: root.toggleNotifications()
      }
    }

    Item {
      id: recordingIndicator
      visible: root.statusService && root.statusService.recording
      implicitWidth: visible ? root.recordingWidth : 0
      implicitHeight: root.implicitHeight
      width: implicitWidth
      height: implicitHeight

      Component.onCompleted: {
        if (root.bar
            && typeof root.bar.registerClickTarget === "function")
          root.bar.registerClickTarget(recordingMouse)
      }
      Component.onDestruction: {
        if (root.bar
            && typeof root.bar.unregisterClickTarget === "function")
          root.bar.unregisterClickTarget(recordingMouse)
      }

      Presentation.InkRow {
        id: recordingRow
        optical: false
        inkGap: root.trim ? root.bar.visualTokens.contentGap : -1
        anchors.centerIn: parent
        spacing: Commons.Style.space(5)

        Ui.OpticalGlyph {
          id: recordingIcon
          readonly property real inkLeft: paintedCenterX - tightWidth / 2
          readonly property real inkRight: paintedCenterX + tightWidth / 2
          anchors.verticalCenter: parent.verticalCenter
          width: Commons.Style.space(16)
          height: width
          text: "󰻂"
          color: root.recordingIconColor
          fontFamily: Commons.Style.font.family
          fontSize: Commons.Style.bar.iconFont

          Timer {
            interval: 100
            repeat: true
            running: recordingIndicator.visible
            property double startedAt: 0
            onRunningChanged: if (running) {
              startedAt = Date.now()
              recordingIcon.opacity = 1
            }
            onTriggered: {
              // Sample the 1200 ms InOutSine cycle, not every display frame.
              const elapsed = Math.round((Date.now() - startedAt) / interval) * interval
              recordingIcon.opacity = 0.25 + 0.75 * (1 + Math.cos(2 * Math.PI * (elapsed % 1200) / 1200)) / 2
            }
          }
        }

        Text {
          id: recordingText
          anchors.verticalCenter: parent.verticalCenter
          text: root.elapsedText()
          color: root.contentColor
          font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
          font.pixelSize: 11
        }
      }

      Presentation.BarMouseArea {
        id: recordingMouse
        bar: root.bar
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: if (root.bar) root.bar.showTooltip(recordingIndicator,
          "Recording · " + root.elapsedText() + "\nClick to stop")
        onExited: if (root.bar) root.bar.hideTooltip(recordingIndicator)
        onActivated: {
          if (root.bar) root.bar.hideTooltip(recordingIndicator)
          root.stopRecording()
        }
      }
    }

    Item {
      id: voxtypeIndicator
      visible: root.statusService && root.statusService.voxtypeActive
      implicitWidth: visible ? root.slot(voxtypeIcon) : 0
      implicitHeight: root.implicitHeight
      width: implicitWidth
      height: implicitHeight

      Presentation.BarGlyph {
        id: voxtypeIcon
        anchors.centerIn: parent
        text: root.statusService && root.statusService.voxtypeState === "recording"
          ? "\ue029" : "\ue65f"
        color: root.statusService
          && root.statusService.voxtypeState === "recording"
          ? root.contentColor
          : Qt.rgba(root.contentColor.r, root.contentColor.g,
              root.contentColor.b, 0.68)
        font.pixelSize: 14

        Timer {
          interval: 100
          repeat: true
          running: voxtypeIndicator.visible && root.statusService
            && root.statusService.voxtypeState === "recording"
          property double startedAt: 0
          onRunningChanged: if (running) {
            startedAt = Date.now()
            voxtypeIcon.opacity = 1
          }
          onTriggered: {
            // Same sampled InOutSine as recording, with its original minimum.
            const elapsed = Math.round((Date.now() - startedAt) / interval) * interval
            voxtypeIcon.opacity = 0.35 + 0.65 * (1 + Math.cos(2 * Math.PI * (elapsed % 1200) / 1200)) / 2
          }
        }
      }

      Ui.WidgetButton {
        anchors.fill: parent
        bar: root.bar
        text: " "
        keepSpace: true
        horizontalMargin: 0
        verticalPadding: 0
        anchors.leftMargin: root.hitMargin(parent)
        anchors.rightMargin: anchors.leftMargin
        tooltipText: root.statusService && root.statusService.voxtypeHint
          ? root.statusService.voxtypeHint
          : root.statusService && root.statusService.voxtypeState === "recording"
            ? "Voxtype recording" : "Voxtype transcribing"
        onPressed: function(button) {
          root.activateVoxtype(button)
        }
      }
    }
  }
}
