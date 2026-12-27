pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons as Commons
import qs.Ui as Ui
import "../hancore.shibumi.state/lib/presentation" as Presentation

ShibumiPanel {
  id: panel

  required property var ownerWidget
  required property var audioBackend

  property var displaySinks: []
  property var displaySources: []
  property var displayStreams: []
  property bool streamDragging: false
  property var leasedPeakBackend: null
  readonly property bool peakLeaseHeld: leasedPeakBackend !== null
  readonly property real outputVolume: audioBackend
    ? Number(audioBackend.outputVolume || 0) : 0
  readonly property bool outputMuted: audioBackend
    ? audioBackend.outputMuted === true : false
  readonly property real inputVolume: audioBackend
    ? Number(audioBackend.inputVolume || 0) : 0
  readonly property bool inputMuted: audioBackend
    ? audioBackend.inputMuted === true : false
  readonly property real microphoneLevel: inputMuted || !audioBackend
    ? 0 : peakToMeter(audioBackend.inputPeak)
  readonly property int renderedSinkCount: displaySinks.length
  readonly property int renderedSourceCount: displaySources.length
  readonly property int renderedStreamCount: displayStreams.length
  readonly property bool hasOutput: audioBackend?.volumeSinkSnapshot?.available === true
  readonly property bool hasInput: audioBackend?.sourceSnapshot?.available === true
  readonly property string outputPercent: Math.round(outputVolume * 100) + "%"
  property string actionError: ""

  owner: ownerWidget
  open: ownerWidget && ownerWidget.opened && audioBackend && audioBackend.ready
  focusTarget: keyCatcher
  padding: 12
  contentWidth: fittedContentWidth(280)
  contentHeight: fittedContentHeight(contentColumn.implicitHeight,
    Commons.Style.space(580))

  function listSnapshot(values) {
    const result = []
    if (!values) return result
    for (let i = 0; i < values.length; i++) {
      if (values[i]) result.push(values[i])
    }
    return result
  }

  function refreshModels() {
    if (!open || !audioBackend) return
    displaySinks = listSnapshot(audioBackend.audioSinks)
    displaySources = listSnapshot(audioBackend.audioSources)
    if (!streamDragging) displayStreams = listSnapshot(audioBackend.audioStreams)
  }

  function scheduleRefresh() {
    if (open) modelRefresh.restart()
  }

  function clearModels() {
    modelRefresh.stop()
    streamDragging = false
    displaySinks = []
    displaySources = []
    displayStreams = []
  }

  function sameNode(left, right) {
    if (!left || !right) return false
    if (left === right) return true
    return left.id !== undefined && right.id !== undefined
      && String(left.id) === String(right.id)
  }

  function peakToMeter(peak) {
    const value = Number(peak || 0)
    if (!isFinite(value) || value <= 0) return 0
    const amplitude = value * value * value
    const db = 20 * Math.log(amplitude) / Math.LN10
    const noiseFloor = -55
    if (db <= noiseFloor) return 0
    return Math.max(0, Math.min(1, (db - noiseFloor) / -noiseFloor))
  }

  function feedback(result) {
    actionError = result?.ok === false ? result.message || "Audio unavailable" : ""
  }

  function adjustOutput(delta) {
    if (hasOutput) feedback(audioBackend.setOutputVolume(outputVolume + delta))
  }

  function sliderKnobColor(muted, sliderEnabled) {
    const stateOpacity = (muted ? 0.55 : 1)
      * (sliderEnabled ? 1 : 0.5)
    return Commons.Util.alpha(controlAccent, controlAccent.a * stateOpacity)
  }

  function releasePeakLease() {
    const backend = leasedPeakBackend
    leasedPeakBackend = null
    if (backend && typeof backend.releasePeakMonitoring === "function")
      backend.releasePeakMonitoring()
  }

  function syncPeakLease() {
    const next = open ? audioBackend : null
    if (next === leasedPeakBackend) return
    releasePeakLease()
    if (next && typeof next.acquirePeakMonitoring === "function"
        && typeof next.releasePeakMonitoring === "function"
        && next.acquirePeakMonitoring() === true)
      leasedPeakBackend = next
  }

  onAudioBackendChanged: {
    syncPeakLease()
    if (open) refreshModels()
  }
  onOpenChanged: {
    syncPeakLease()
    if (open) {
      refreshModels()
      scheduleRefresh()
    } else {
      actionError = ""
      clearModels()
    }
  }

  Component.onDestruction: releasePeakLease()

  Item {
    width: 0
    height: 0
    visible: false

    Connections {
      target: panel.audioBackend
      function onAudioSinksChanged() { panel.scheduleRefresh() }
      function onAudioSourcesChanged() { panel.scheduleRefresh() }
      function onAudioStreamsChanged() { panel.scheduleRefresh() }
    }

    Timer {
      id: modelRefresh
      interval: 75
      repeat: false
      onTriggered: panel.refreshModels()
    }
  }

  Ui.PanelKeyCatcher {
    id: keyCatcher
    anchors.fill: parent
    onCloseRequested: panel.ownerWidget.close()
    onTabRequested: function(direction) { panel.ownerWidget.switchPanel(direction) }
    onMoveRequested: function(dx, _dy) {
      if (dx !== 0) panel.adjustOutput(dx * 0.05)
    }

    Flickable {
      id: scroller
      anchors.fill: parent
      anchors.leftMargin: -outputSlider.knobSize
      anchors.rightMargin: -outputSlider.knobSize
      clip: true
      flickableDirection: Flickable.VerticalFlick
      contentWidth: width
      contentHeight: contentColumn.implicitHeight
      boundsBehavior: Flickable.StopAtBounds
      interactive: contentHeight > height && !panel.streamDragging

      Column {
        id: contentColumn
        x: outputSlider.knobSize
        width: scroller.width - 2 * x
        spacing: Commons.Style.space(8)

        Presentation.PanelHead {
          id: head
          panel: panel
          icon: panel.outputMuted ? "volume_off" : "volume_up"
          wrapTitle: true
          title: panel.audioBackend?.sinkSnapshot
            ? panel.audioBackend.nodeLabel(panel.audioBackend.sinkSnapshot) : "Volume"
          status: !panel.hasOutput ? "Output unavailable" : "Volume · " + panel.outputPercent
          Presentation.PanelSwitch {
            panel: panel
            label: "Audio output"
            enabled: panel.hasOutput
            checked: enabled && !panel.outputMuted
            onToggled: panel.feedback(panel.audioBackend.toggleOutputMute())
          }
        }

        Text {
          width: parent.width
          text: panel.actionError
          visible: text !== ""
          textFormat: Text.PlainText
          wrapMode: Text.Wrap
          color: panel.controlAccent
          font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
          font.pixelSize: Commons.Style.font.caption
        }

        PanelDivider {}

        Column {
          id: outputControl
          width: parent.width
          Item {
            width: parent.width
            height: Commons.Style.space(18)
            SectionLabel { text: "OUTPUT"; anchors.verticalCenter: parent.verticalCenter }
            LevelText {
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              text: !panel.hasOutput ? "—" : panel.outputMuted ? "Muted" : panel.outputPercent
            }
          }
          Presentation.PanelSlider {
            id: outputSlider
            bar: panel.bar
            maximum: 1
            value: panel.hasOutput ? panel.outputVolume : 0
            trackColor: panel.controlActiveFillColor
            fillColor: panel.outputMuted
              ? Commons.Util.alpha(panel.controlAccent, 0.4) : panel.controlAccent
            knobColor: panel.sliderKnobColor(panel.outputMuted, outputSlider.enabled)
            enabled: panel.hasOutput
            onMoved: function(value) { panel.feedback(panel.audioBackend.setOutputVolume(value)) }
          }
          Repeater {
            model: panel.displaySinks
            DeviceRow {
              required property var modelData
              node: modelData
              sourceDevice: false
            }
          }
        }

        PanelDivider { visible: panel.hasInput }

        Column {
          width: parent.width
          visible: panel.hasInput
          Item {
            width: parent.width
            height: microphone.height
            SectionLabel { text: "INPUT"; anchors.verticalCenter: parent.verticalCenter }
            LevelText {
              anchors.right: microphone.left
              anchors.rightMargin: Commons.Style.space(8)
              anchors.verticalCenter: parent.verticalCenter
              text: panel.inputMuted ? "Muted" : Math.round(panel.inputVolume * 100) + "%"
            }
            Presentation.PanelAction {
              id: microphone
              panel: panel
              anchors.right: parent.right
              icon: panel.inputMuted ? "mic_off" : "mic"
              label: panel.inputMuted ? "Unmute mic" : "Mute mic"
              current: panel.inputMuted
              onClicked: panel.feedback(panel.audioBackend.toggleInputMute())
            }
          }
          Presentation.PanelSlider {
            id: inputSlider
            bar: panel.bar
            maximum: 1
            value: panel.inputVolume
            trackColor: panel.controlActiveFillColor
            fillColor: panel.inputMuted
              ? Commons.Util.alpha(panel.controlAccent, 0.4) : panel.controlAccent
            knobColor: panel.sliderKnobColor(panel.inputMuted, inputSlider.enabled)
            enabled: panel.hasInput
            onMoved: function(value) { panel.feedback(panel.audioBackend.setInputVolume(value)) }
          }
          Rectangle {
            width: parent.width
            height: Commons.Style.space(4)
            radius: height / 2
            color: panel.controlFillColor
            border.color: panel.controlBorderColor
            border.width: 1
            Rectangle {
              width: parent.width * panel.microphoneLevel
              height: parent.height
              radius: parent.radius
              color: panel.controlAccent
              Behavior on width {
                NumberAnimation { duration: 70; easing.type: Easing.OutCubic }
              }
            }
          }
          Item {
            visible: panel.renderedSourceCount > 0
            width: parent.width
            height: (outputSlider.height - outputSlider.trackHeight) / 2
          }
          Repeater {
            model: panel.displaySources
            DeviceRow {
              required property var modelData
              node: modelData
              sourceDevice: true
            }
          }
        }

        PanelDivider { visible: panel.displayStreams.length > 0 }

        Column {
          width: parent.width
          spacing: Commons.Style.space(4)
          visible: panel.displayStreams.length > 0
          SectionLabel { text: "APPS" }
          Repeater {
            model: panel.displayStreams
            StreamRow {
              required property var modelData
              node: modelData
            }
          }
        }
      }
    }
  }

  component SectionLabel: Text {
    x: -head.bearing
    color: panel.controlMutedHigh
    font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
    font.pixelSize: Commons.Style.font.caption
    font.letterSpacing: 1
    renderType: Text.NativeRendering
  }

  component LevelText: Text {
    anchors.rightMargin: -head.bearing
    color: panel.controlForeground
    font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
    font.pixelSize: Commons.Style.font.body
    renderType: Text.NativeRendering
  }

  component PanelDivider: Rectangle {
    width: contentColumn.width
    height: 1
    color: panel.dividerColor
  }

  component DeviceRow: Rectangle {
    id: deviceRow
    required property var node
    required property bool sourceDevice
    readonly property var activeNode: sourceDevice
      ? panel.audioBackend?.sourceSnapshot : panel.audioBackend?.sinkSnapshot
    readonly property bool current: panel.sameNode(node, activeNode)
    x: -head.gutter
    width: contentColumn.width + 2 * head.gutter
    height: Commons.Style.space(24) + (deviceName.lineCount > 1 ? Commons.Style.space(16) : 0)
    radius: panel.controlRadius
    color: deviceMouse.containsMouse ? panel.controlHoverFillColor : "transparent"

    Rectangle {
      anchors.verticalCenter: parent.verticalCenter
      x: head.gutter
      width: Commons.Style.space(7); height: width
      radius: width / 2
      color: deviceRow.current ? panel.controlAccent : "transparent"
      border.color: deviceRow.current ? panel.controlAccent : panel.controlMutedHigh
    }
    Text {
      id: deviceName
      x: head.gutter + head.textX
      width: parent.width - x - head.gutter
      anchors.verticalCenter: parent.verticalCenter
      text: panel.audioBackend.nodeLabel(deviceRow.node)
      textFormat: Text.PlainText
      wrapMode: Text.Wrap; maximumLineCount: 2
      color: panel.controlForeground
      font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
      font.pixelSize: Commons.Style.font.body
      elide: Text.ElideRight
      renderType: Text.NativeRendering
    }
    MouseArea {
      id: deviceMouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: panel.feedback(deviceRow.sourceDevice
        ? panel.audioBackend.setDefaultSource(deviceRow.node.id)
        : panel.audioBackend.setDefaultSink(deviceRow.node.id))
    }
  }

  component StreamRow: Item {
    id: streamRow
    required property var node
    width: contentColumn.width
    height: muteIcon.height + streamSlider.implicitHeight

    Presentation.PanelGlyph {
      id: muteIcon
      width: head.slot; height: head.slot
      text: streamRow.node.muted ? "volume_off" : "volume_up"
      color: streamRow.node.muted ? panel.controlMutedHigh : panel.controlForeground
    }
    MouseArea {
      anchors.fill: muteIcon
      cursorShape: Qt.PointingHandCursor
      onClicked: panel.feedback(panel.audioBackend.toggleStreamMute(streamRow.node.id))
    }
    Text {
      anchors.left: parent.left
      anchors.leftMargin: head.textX
      anchors.right: streamPercent.left
      anchors.rightMargin: Commons.Style.space(5)
      anchors.verticalCenter: muteIcon.verticalCenter
      text: panel.audioBackend.streamLabel(streamRow.node)
      textFormat: Text.PlainText
      maximumLineCount: 1
      color: panel.controlForeground
      opacity: streamRow.node.muted ? 0.46 : 1
      font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
      font.pixelSize: Commons.Style.font.body
      elide: Text.ElideRight
      renderType: Text.NativeRendering
    }

    LevelText {
      id: streamPercent
      anchors.right: parent.right
      anchors.verticalCenter: muteIcon.verticalCenter
      text: Math.round(Number(streamRow.node.volume) * 100) + "%"
    }

    Presentation.PanelSlider {
      id: streamSlider
      objectName: "audioStreamSlider"
      onDraggingChanged: {
        panel.streamDragging = dragging
        if (!dragging) panel.scheduleRefresh()
      }
      anchors.bottom: parent.bottom
      bar: panel.bar
      maximum: 1
      value: streamRow.node ? Number(streamRow.node.volume || 0) : 0
      trackColor: panel.controlActiveFillColor
      fillColor: streamRow.node && streamRow.node.muted
        ? Commons.Util.alpha(panel.controlAccent, 0.4)
        : panel.controlAccent
      knobColor: streamRow.node && streamRow.node.muted
        ? Commons.Util.alpha(panel.controlAccent, 0.55)
        : panel.controlAccent
      onMoved: function(value) {
        panel.feedback(panel.audioBackend.setStreamVolume(streamRow.node.id, value))
      }
    }
  }
}
