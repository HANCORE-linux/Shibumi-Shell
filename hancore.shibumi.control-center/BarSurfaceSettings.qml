pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons as Commons

Column {
  id: root

  required property var controller
  property real uiScale: 1
  property color foreground: Commons.Color.menu.text
  property color accent: Commons.Color.menu.selectedText
  property bool v2Active: false
  property bool showSurface: true
  property bool showAccent: true
  readonly property bool paper: controller.barPresentation.shellStyle === "paper"
  readonly property bool glassRequested: !paper && controller.bar?.barConfig?.background === "glassy"
  readonly property var effectOptions: {
    const options = [{ key: "border", label: "Border", detail: "Outline the bar" }]
    if (v2Active && !paper)
      options.push({ key: "panelBorder", label: "Panels", detail: controller.activeFamily === "v3" ? "Outline panels and tags" : "Outline connected panels and tooltips" })
    if (!v2Active || controller.barPresentation.shellStyle !== "notch")
      options.push({ key: "shadow", label: "Shadow", detail: "Soft depth behind the bar" })
    if (!paper) options.push({ key: "opaque", label: "Opaque", detail: "Solid bar and panels" },
      { key: "glass", label: "Glass", detail: "Blur the desktop behind the bar and panels" })
    return options
  }
  readonly property var radiusOptions: v2Active
    ? []
    : [
        { value: "large", label: "Radius 12" },
        { value: "small", label: "Radius 6" }
      ]
  readonly property var colorOptions: [
    { value: "accent", label: "A" },
    { value: "color01", label: "01" },
    { value: "color02", label: "02" },
    { value: "color03", label: "03" },
    { value: "color04", label: "04" },
    { value: "color05", label: "05" },
    { value: "color06", label: "06" },
    { value: "color07", label: "07" },
    { value: "foreground", label: "FG" }
  ]
  readonly property int previewEffectOptionCount:
    showSurface ? effectOptions.length : 0
  readonly property bool ready:
    effectRepeater.count === (showSurface ? effectOptions.length : 0)
    && radiusRepeater.count === (showSurface ? radiusOptions.length : 0)
    && colorRepeater.count === (showAccent ? colorOptions.length : 0)

  width: parent ? parent.width : 1
  spacing: Commons.Style.space(8)

  SectionLabel {
    visible: root.showSurface
    text: "BAR SURFACE"
  }

  Row {
    id: effectRow
    width: parent.width
    height: Commons.Style.space(52)
    spacing: Commons.Style.space(6)
    visible: root.showSurface

    Repeater {
      id: effectRepeater
      model: root.showSurface ? root.effectOptions : []

      delegate: SurfaceEffectChoice {
        required property var modelData
        readonly property string setting: root.v2Active && root.controller.activeFamily !== "v3"
          && effectKey === "shadow" ? "v2Shadow" : effectKey
        width: (effectRow.width - effectRow.spacing * (root.effectOptions.length - 1))
          / root.effectOptions.length
        controller: root.controller
        effectKey: modelData.key
        label: modelData.label
        detail: modelData.detail
        foreground: root.foreground
        accent: root.accent
        uiScale: root.uiScale
        enabled: effectKey !== "shadow" || !root.glassRequested
        opacity: enabled ? 1 : 0.4
        selected: effectKey === "glass" ? root.glassRequested
          : effectKey === "opaque" ? !root.glassRequested
          : root.controller.barPresentation[setting] ?? (setting !== "shadow")
        onClicked: {
          if (effectKey === "opaque" || effectKey === "glass") {
            if (!selected) root.controller.bar.setBarBackground(effectKey === "glass")
          } else root.controller.setBarPresentation(setting, !selected)
        }
      }
    }
  }

  Row {
    id: radiusRow
    width: parent.width
    height: visible ? Commons.Style.space(30) : 0
    spacing: Commons.Style.space(4)
    visible: root.showSurface && root.radiusOptions.length > 0

    Repeater {
      id: radiusRepeater
      model: root.showSurface ? root.radiusOptions : []

      delegate: CompactSettingChoice {
        required property var modelData
        width: (parent.width - parent.spacing) / 2
        controller: root.controller
        label: modelData.label
        selected: String(root.controller.barPresentation.radius || "large")
          === modelData.value
        foreground: root.foreground
        accent: root.accent
        uiScale: root.uiScale
        controlHeight: radiusRow.height
        onClicked: root.controller.setBarPresentation(
          "radius", modelData.value)
      }
    }
  }

  SectionLabel {
    visible: root.showAccent
    text: "BAR ACCENT"
  }

  Swatches { id: colorRepeater; visible: root.showAccent }

  Loader {
    width: parent.width
    active: root.showAccent && root.paper
    sourceComponent: Column {
      spacing: root.spacing
      SectionLabel { text: 'THREAD COLOR' }
      Row {
        width: parent.width; spacing: Commons.Style.space(6)
        CompactSettingChoice {
          label: 'Same as accent'; width: parent.width * .27
          controller: root.controller; foreground: root.foreground; accent: root.accent
          horizontalPadding: 2; controlHeight: Commons.Style.space(26)
          fontSize: Math.min(Commons.Style.font.bodySmall * root.uiScale, width / 10)
          selected: !root.controller.requestedStateConfig.v3Thread
          border.width: activeFocus ? 2 : 1
          onClicked: root.controller.stateService.setThreadColor('')
        }
        Swatches { width: parent.width * .73 - parent.spacing; thread: true }
      }
      Swatches { thread: true; fixed: true; columns: 6 }
    }
  }

  component Swatches: Grid {
    id: strip
    property bool thread: false
    property bool fixed: false
    readonly property alias count: choices.count
    width: parent.width
    columns: 9
    columnSpacing: Commons.Style.space(6)
    Repeater {
      id: choices
      model: !root.showAccent ? [] : !strip.fixed ? root.colorOptions
        : Object.keys(root.controller.stateService.threadColors).map(value => ({value, label:value[0].toUpperCase()+value.slice(1)}))

      delegate: Rectangle {
        id: swatch
        required property var modelData
        readonly property bool selected: (strip.thread ? root.controller.requestedStateConfig.v3Thread
          : root.controller.barPresentation.accent || 'color01') === modelData.value
        readonly property color ink: strip.fixed ? (color.g > .48 ? 'black' : 'white')
          : root.controller.contrastColor(swatch.modelData.value)
        function choose() {
          if (strip.thread) root.controller.stateService.setThreadColor(modelData.value)
          else root.controller.setBarPresentation('accent', modelData.value)
        }
        readonly property bool hovered: swatchMouse.containsMouse
        width: (strip.width - strip.columnSpacing * (strip.columns - 1)) / strip.columns
        height: Commons.Style.space(26)
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: (strip.thread ? 'Thread color ' : 'Bar accent ') + swatch.modelData.label
        radius: root.controller.controlRadius
        color: strip.fixed ? root.controller.stateService.threadColors[modelData.value] : root.controller.accentColor(modelData.value)
        border.width: activeFocus ? 2 : 1
        border.color: activeFocus ? ink : root.controller.controlBorderColor
        scale: hovered ? 1.04 : 1
        z: hovered ? 1 : 0

        Behavior on scale {
          NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
        }

        Text {
          anchors.centerIn: parent
          text: swatch.modelData.label
          color: swatch.ink
          font.family: root.controller.marketFont
          font.pixelSize: Commons.Style.font.caption * root.uiScale
          font.weight: Font.Medium
        }

        Rectangle {
          anchors.horizontalCenter: parent.horizontalCenter
          anchors.bottom: parent.bottom
          anchors.bottomMargin: Commons.Style.space(3)
          width: Math.min(swatch.width - 6, Commons.Style.space(18))
          height: 2
          radius: 1
          visible: swatch.selected
          color: swatch.ink
        }

        MouseArea {
          id: swatchMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: swatch.choose()
        }

        Keys.onReturnPressed: choose()
        Keys.onEnterPressed: choose()
        Keys.onSpacePressed: choose()
      }
    }
  }

  component SectionLabel: Text {
    color: root.foreground
    opacity: 0.54
    font.family: root.controller.marketFont
    font.pixelSize: Commons.Style.font.caption * root.uiScale
    font.weight: Font.DemiBold
    font.letterSpacing: 1
  }
}
