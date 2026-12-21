pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons as Commons
import qs.Ui as Ui
import "../hancore.shibumi.state/lib/presentation" as Presentation

ShibumiPanel {
  id: panel

  required property var ownerWidget
  required property var monitorService
  readonly property string family: bar ? bar.fontFamily : Commons.Style.font.family
  readonly property var focused: monitorService.displays.find(d => d.name === monitorService.focusedMonitor)
  readonly property var mode: monitorService.modeDisplay
  readonly property var resolutions: mode?.resolutions || []
  readonly property var refreshes: mode?.refreshes || []

  property string cursorSection: ""
  property int cursorIndex: 0
  property bool cursorActive: false
  readonly property var visibleSections: {
    const result = []
    if (monitorService.brightnessAvailable) result.push("brightness")
    if (monitorService.textSizeAvailable) result.push("textsize")
    result.push("scale")
    if (resolutions.length > 1) result.push("resolution")
    if (refreshes.length > 1) result.push("refresh")
    if (monitorService.displays.length > 1) result.push("displays")
    return result
  }

  owner: ownerWidget
  open: ownerWidget.opened && monitorService && monitorService.ready
  focusTarget: keyCatcher
  contentWidth: fittedContentWidth(Commons.Style.space(380))
  contentHeight: fittedContentHeight(contentColumn.implicitHeight,
    Commons.Style.space(620))

  function specs(display) {
    if (!display) return ""
    return [display.width && display.height ? display.width + "×" + display.height : "",
      display.refreshRate > 0 ? Math.round(display.refreshRate) + " Hz" : ""].filter(Boolean).join(" · ")
  }

  function resetCursor() {
    cursorSection = visibleSections[0]
    cursorIndex = cursorSection === "scale" ? 0 : -1
    cursorActive = false
  }

  function refreshDisplayState() {
    return monitorService && typeof monitorService.refresh === "function"
      ? monitorService.refresh() : false
  }

  function select(section, index) {
    cursorActive = true
    cursorSection = section
    cursorIndex = index
  }

  function moveVertical(delta) {
    if (cursorSection === "displays" && cursorIndex + delta >= 0) {
      cursorIndex = Math.min(monitorService.displays.length - 1, cursorIndex + delta)
      return
    }
    const next = visibleSections[visibleSections.indexOf(cursorSection) + delta]
    if (next) select(next, next === "brightness" || next === "textsize" ? -1 : 0)
  }

  function choices(section) {
    return section === "scale" ? monitorService.scaleValues : section === "resolution"
      ? resolutions : section === "refresh" ? refreshes : []
  }

  function moveHorizontal(delta) {
    if (cursorSection === "brightness") {
      monitorService.setBrightness(monitorService.brightnessPercent + delta * 5)
      return
    }
    if (cursorSection === "textsize") {
      monitorService.adjustTextSize(delta)
      return
    }
    const count = choices(cursorSection).length
    if (count) cursorIndex = Math.max(0, Math.min(count - 1, cursorIndex + delta))
  }

  function isCurrent(section, option) {
    if (section === "scale") return monitorService.normalizeScale(monitorService.monitorScale)
      === monitorService.normalizeScale(option)
    return mode && (section === "resolution" ? mode.current === option
      : Math.round(mode.refreshRate) === Number(option.label))
  }

  function activate(section, index) {
    if (section === "displays") {
      const display = monitorService.displays[index]
      if (display && monitorService.displayToggleAvailable && (!display.enabled || monitorService.enabledDisplayCount > 1))
        monitorService.toggleDisplay(display.name, display.enabled)
      return
    }
    const option = choices(section)[index]
    if (!option || isCurrent(section, option)) return
    if (section === "scale") return monitorService.setScale(option)
    if (!mode || mode.name !== focused?.name) return
    if (section === "refresh") return monitorService.setResolution(mode.name, mode.current + "@" + option.rate)
    // Match Omarchy's resolution helper: fastest advertised rate for the new size.
    let rate = 0
    for (const entry of focused.availableModes || []) {
      if (entry.startsWith(option + "@")) rate = Math.max(rate, parseFloat(entry.split("@")[1]) || 0)
    }
    if (rate > 0) monitorService.setResolution(mode.name, option + "@" + Number(rate.toFixed(2)))
  }

  function ensureVisible(item) {
    if (!item || !scroller) return
    const point = item.mapToItem(contentColumn, 0, 0)
    const top = point.y
    const bottom = top + item.height
    if (top < scroller.contentY) scroller.contentY = Math.max(0, top - 6)
    else if (bottom > scroller.contentY + scroller.height)
      scroller.contentY = Math.max(0, bottom - scroller.height + 6)
  }

  onOpenChanged: if (open) { resetCursor(); scroller.contentY = 0 }
  onVisibleSectionsChanged: {
    if (visibleSections.indexOf(cursorSection) < 0) resetCursor()
    else if (cursorIndex >= 0) cursorIndex = Math.min(cursorIndex,
      (cursorSection === "displays" ? monitorService.displays : choices(cursorSection)).length - 1)
  }

  Ui.PanelKeyCatcher {
    id: keyCatcher
    anchors.fill: parent
    onCloseRequested: panel.ownerWidget.close()
    onTabRequested: function(direction) { panel.ownerWidget.switchPanel(direction) }
    onMoveRequested: function(dx, dy) {
      if (!panel.cursorActive) {
        panel.cursorActive = true
        return
      }
      if (dy !== 0) panel.moveVertical(dy)
      else if (dx !== 0) panel.moveHorizontal(dx)
    }
    onActivateRequested: if (panel.cursorActive) panel.activate(panel.cursorSection, panel.cursorIndex)

    Flickable {
      id: scroller
      anchors.fill: parent
      anchors.leftMargin: -textSizeSlider.knobSize
      anchors.rightMargin: -textSizeSlider.knobSize
      clip: true
      contentWidth: width
      contentHeight: contentColumn.implicitHeight
      flickableDirection: Flickable.VerticalFlick
      boundsBehavior: Flickable.StopAtBounds
      interactive: contentHeight > height

      Column {
        id: contentColumn
        x: textSizeSlider.knobSize
        width: scroller.width - 2 * x
        spacing: Commons.Style.space(10)

        Presentation.PanelHead {
          id: head
          panel: panel
          icon: "brightness_7"
          title: panel.monitorService.focusedMonitor || "Display controls"
          status: panel.specs(panel.focused)
          value: panel.monitorService.brightnessAvailable ? panel.monitorService.brightnessPercent + "%" : ""
          Presentation.PanelAction {
            panel: panel; icon: "refresh"; label: "Refresh display state"
            onClicked: panel.refreshDisplayState()
          }
        }
        Ui.PanelSeparator { width: parent.width }
        SectionLabel { visible: !panel.monitorService.brightnessAvailable; text: "NO CONTROLLABLE BACKLIGHT" }

        Column {
          width: parent.width
          visible: panel.monitorService.brightnessAvailable
          spacing: Commons.Style.space(5)
          SectionLabel { text: "BRIGHTNESS"; color: brightnessRow.hasCursor ? panel.controlAccent : panel.controlMutedHigh }
          Item {
            id: brightnessRow
            width: parent.width; height: minus.height
            readonly property bool hasCursor: panel.cursorActive && panel.cursorSection === "brightness"
            onHasCursorChanged: if (hasCursor) panel.ensureVisible(brightnessRow)
            Presentation.PanelAction {
              id: minus
              panel: panel; icon: "remove"; label: "Decrease brightness by 5%"
              onClicked: panel.monitorService.setBrightness(panel.monitorService.brightnessPercent - 5)
            }
            Item {
              anchors.fill: parent
              anchors.leftMargin: minus.width + Commons.Style.space(10)
              anchors.rightMargin: plus.width + Commons.Style.space(10)
              Presentation.PanelSlider {
                id: brightnessSlider
                anchors.verticalCenter: parent.verticalCenter
                bar: panel.bar
                minimum: 1; maximum: 100; step: 1; integer: true
                trackColor: panel.controlActiveFillColor
                fillColor: panel.controlAccent
                knobColor: panel.controlAccent
                value: panel.monitorService.brightnessPercent
                onMoved: value => panel.monitorService.previewBrightness(value)
                onReleased: value => panel.monitorService.setBrightness(value)
              }
            }
            Presentation.PanelAction {
              id: plus
              anchors.right: parent.right
              panel: panel; icon: "add"; label: "Increase brightness by 5%"
              onClicked: panel.monitorService.setBrightness(panel.monitorService.brightnessPercent + 5)
            }
            HoverHandler { onHoveredChanged: if (hovered) panel.select("brightness", -1) }
          }
        }

        Column {
          width: parent.width
          visible: panel.monitorService.textSizeAvailable
          spacing: Commons.Style.space(5)
          SectionLabel {
            text: "TEXT SIZE"
            value: (textSizeSlider.dragging ? panel.monitorService.textSizeStops[Math.round(textSizeSlider.liveValue)]
              : panel.monitorService.textSizePx) + "px"
          }
          Ui.CursorSurface {
            id: textSizeRow
            radius: panel.controlRadius
            width: parent.width
            height: textSizeSlider.implicitHeight
              + Commons.Style.spacing.controlGap
            hasCursor: panel.cursorActive
              && panel.cursorSection === "textsize" && panel.cursorIndex === -1
            foreground: panel.controlForeground
            accent: panel.controlAccent
            outline: true
            onHasCursorChanged: if (hasCursor) panel.ensureVisible(textSizeRow)

            // Keep the shared slider's pointer, wheel and drag handling. V1
            // paints individual stops, V2 its existing segmented track.
            Repeater {
              model: panel.shellStyle === "shibumi" ? panel.monitorService.textSizeStops.length : 0
              Rectangle {
                required property int index
                readonly property bool current: index === Math.round(textSizeSlider.liveValue)
                width: Commons.Style.space(2); height: Commons.Style.space(current ? 12 : 8)
                x: index * (parent.width - width) / Math.max(1, textSizeSlider.maximum)
                anchors.verticalCenter: parent.verticalCenter
                radius: 1; color: current ? panel.controlAccent : panel.controlBorderColor
              }
            }
            Row {
              id: v2TextSizeSegments
              visible: panel.shellStyle !== "shibumi"
              anchors.left: parent.left
              anchors.right: parent.right
              anchors.verticalCenter: textSizeSlider.verticalCenter
              height: textSizeSlider.trackHeight
              spacing: Commons.Style.space(2)
              readonly property int segmentCount: Math.max(0,
                panel.monitorService.textSizeStops.length - 1)

              Repeater {
                model: Math.max(0,
                  panel.monitorService.textSizeStops.length - 1)

                Rectangle {
                  required property int index
                  width: (v2TextSizeSegments.width
                    - v2TextSizeSegments.spacing
                      * Math.max(0, v2TextSizeSegments.segmentCount - 1))
                    / Math.max(1, v2TextSizeSegments.segmentCount)
                  height: v2TextSizeSegments.height
                  radius: height / 2
                  color: panel.controlActiveFillColor

                  Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: parent.width * Math.max(0, Math.min(1,
                      textSizeSlider.progress
                        * v2TextSizeSegments.segmentCount - parent.index))
                    radius: parent.radius
                    color: panel.controlAccent
                  }
                }
              }
            }

            Presentation.PanelSlider {
              id: textSizeSlider
              anchors.verticalCenter: parent.verticalCenter
              bar: panel.bar
              minimum: 0
              maximum: Math.max(0,
                panel.monitorService.textSizeStops.length - 1)
              step: 1
              integer: true
              opacity: panel.shellStyle === "shibumi" ? 0 : 1
              trackColor: "transparent"; fillColor: "transparent"
              knobColor: panel.controlAccent
              value: panel.monitorService.textSizeIndex
              onReleased: function(value) {
                const index = Math.max(0, Math.min(
                  panel.monitorService.textSizeStops.length - 1,
                  Math.round(value)))
                panel.monitorService.setTextSize(
                  panel.monitorService.textSizeStops[index])
              }
            }
            HoverHandler { onHoveredChanged: if (hovered) panel.select("textsize", -1) }
          }
        }

        ChoiceRow { section: "scale"; caption: "SCALE"; perLine: options.length }
        ChoiceRow {
          section: "resolution"; caption: "RESOLUTION"; perLine: Math.min(3, options.length || 1)
          value: panel.mode?.current.replace("x", "×") || ""
        }
        ChoiceRow {
          section: "refresh"; caption: "REFRESH RATE"; perLine: 4
          value: panel.mode ? Math.round(panel.mode.refreshRate) + " Hz" : ""
        }
        Ui.PanelSeparator { width: parent.width; visible: displays.visible }
        Column {
          id: displays
          width: parent.width
          spacing: Commons.Style.space(5)
          visible: panel.monitorService.displays.length > 1
          SectionLabel { text: "DISPLAYS" }
          Repeater {
            model: panel.monitorService.displays
            delegate: DisplayRow { width: contentColumn.width }
          }
        }
      }
    }
  }

  component SectionLabel: Item {
    property alias text: caption.text
    property alias value: reading.text
    property alias color: caption.color
    width: parent.width; height: Commons.Style.space(15)
    Text {
      id: caption
      x: -head.bearing
      color: panel.controlMutedHigh; font.family: panel.family
      font.pixelSize: Commons.Style.font.caption; font.letterSpacing: 1
      renderType: Text.NativeRendering
    }
    Text {
      id: reading
      anchors.right: parent.right; anchors.rightMargin: -head.bearing
      color: panel.controlForeground; font.family: panel.family
      font.pixelSize: Commons.Style.font.body; renderType: Text.NativeRendering
    }
  }

  component ChoiceRow: Column {
    id: row
    required property string section
    required property int perLine
    property alias caption: label.text
    property alias value: label.value
    readonly property var options: panel.choices(section)
    visible: options.length > 1
    width: parent.width; spacing: Commons.Style.space(5)
    SectionLabel { id: label }
    Grid {
      width: parent.width; columns: row.perLine; spacing: Commons.Style.space(5)
      Repeater {
        model: row.options
        delegate: Presentation.PanelAction {
          id: choice
          required property var modelData
          required property int index
          panel: panel
          width: (parent.width - parent.spacing * (row.perLine - 1)) / row.perLine
          label: row.section === "scale" ? modelData + "x" : row.section === "refresh"
            ? modelData.label : modelData.replace("x", "×")
          current: panel.isCurrent(row.section, modelData)
          readonly property bool marked: panel.cursorActive && panel.cursorSection === row.section && panel.cursorIndex === index
          onMarkedChanged: if (marked) panel.ensureVisible(choice)
          onHoveredChanged: if (hovered) panel.select(row.section, index)
          onClicked: {
            panel.select(row.section, index)
            panel.activate(row.section, index)
          }
          Rectangle {
            visible: choice.marked; color: panel.controlAccent
            width: parent.width / 2; height: 2
            anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom
          }
        }
      }
    }
  }

  component DisplayRow: Item {
    id: row
    required property var modelData
    required property int index
    readonly property bool marked: panel.cursorActive && panel.cursorSection === "displays" && panel.cursorIndex === index
    onMarkedChanged: if (marked) panel.ensureVisible(row)
    height: Commons.Style.space(28)
    Presentation.PanelGlyph {
      width: head.slot; height: parent.height; text: "monitor"
      color: row.marked ? panel.controlAccent : panel.controlForeground
    }
    Text {
      x: head.textX; width: Math.max(0, detail.x - x - head.gutter)
      anchors.verticalCenter: parent.verticalCenter
      text: row.modelData.name || "Display"; textFormat: Text.PlainText; elide: Text.ElideRight
      color: row.marked ? panel.controlAccent : panel.controlForeground
      font.family: panel.family; font.pixelSize: Commons.Style.font.body
      renderType: Text.NativeRendering
    }
    Text {
      id: detail
      anchors.right: parent.right; anchors.rightMargin: -head.bearing
      anchors.verticalCenter: parent.verticalCenter
      text: [panel.specs(row.modelData), row.modelData.focused ? "Focused"
        : !row.modelData.enabled ? "Disabled" : ""].filter(Boolean).join(" · ")
      color: panel.controlMutedHigh; font.family: panel.family
      font.pixelSize: Commons.Style.font.caption; renderType: Text.NativeRendering
    }
    MouseArea {
      anchors.fill: parent
      hoverEnabled: true
      enabled: panel.monitorService.displayToggleAvailable && (!row.modelData.enabled || panel.monitorService.enabledDisplayCount > 1)
      cursorShape: Qt.PointingHandCursor
      onContainsMouseChanged: if (containsMouse) panel.select("displays", row.index)
      onClicked: panel.activate("displays", row.index)
    }
  }
}
