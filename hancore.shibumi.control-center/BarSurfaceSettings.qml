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
  readonly property bool glassRequested: controller.bar?.barConfig?.background === "glassy"
  readonly property var effectOptions: {
    const options = [{ key: "border", label: "Border", detail: "Outline the bar" }]
    if (v2Active && !paper)
      options.push({ key: "panelBorder", label: "Panels", detail: controller.activeFamily === "v3" ? "Outline panels and tags" : "Outline connected panels and tooltips" })
    if (!v2Active || controller.barPresentation.shellStyle !== "notch")
      options.push({ key: "shadow", label: "Shadow", detail: "Soft depth behind the bar" })
    options.push({ key: "opaque", label: "Opaque", detail: "Solid bar and panels" },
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
        opacity: enabled ? 1 : root.controller.labelOpacity(.4)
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

  Swatches {
    id: colorRepeater
    visible: root.showAccent
    title: 'Bar accent'
    current: root.controller.requestedStateConfig.presentation?.accent || 'color01'
    onChosen: key => root.controller.setBarPresentation('accent', key)
  }

  Loader {
    width: parent.width
    active: root.showAccent && (root.paper || root.controller.barPresentation.shellStyle === 'light')
    visible: active
    sourceComponent: Column {
      spacing: root.spacing
      SectionLabel { text: 'SIGN COLOR' }
      Swatches {
        title: 'Sign color'; resetLabel: 'Theme'
        current: root.controller.requestedStateConfig.v3SignColor || ''
        onChosen: key => root.controller.stateService.setSignColor(key)
      }
      SectionLabel { text: root.paper ? 'THREAD COLOR' : 'FRAME COLOR' }
      Swatches {
        title: root.paper ? 'Thread color' : 'Frame color'
        resetLabel: root.paper ? '' : 'Off'
        current: root.paper ? root.controller.requestedStateConfig.v3Thread || colorRepeater.current
          : root.controller.requestedStateConfig.v3FrameColor || ''
        onChosen: key => {
          if (root.paper) root.controller.stateService.setThreadColor(key)
          else root.controller.stateService.setFrameColor(key)
        }
      }
      SectionLabel { visible: root.paper; text: 'THREAD END' }
      PaperChoices {}
      SectionLabel { visible: root.paper; text: 'ANIMATION' }
      PaperChoices { animation: true }
      component PaperChoices: Row {
        id: choicesRow
        property bool animation: false
        visible: root.paper
        width: parent.width; spacing: Commons.Style.space(6)
        Repeater {
          id: options
          model: !root.paper ? [] : choicesRow.animation ? ['Off','Breeze','Lantern'] : ['Loop','Coil','Bow','Loose']
          delegate: CompactSettingChoice {
            id: choice
            required property string modelData
            readonly property string key: modelData.toLowerCase()
            width: (choicesRow.width - (options.count-1)*choicesRow.spacing)/options.count
            controlHeight: Commons.Style.space(30)
            controller: root.controller; foreground: root.foreground; accent: root.accent
            label: modelData; uiScale: root.uiScale
            selected: (choicesRow.animation ? controller.requestedStateConfig.v3PaperAnimation ?? 'off'
              : controller.requestedStateConfig.v3ThreadEnd ?? 'loop') === key
            Accessible.name: (choicesRow.animation ? 'Animation: ' : 'Thread end: ') + label
            Accessible.description: selected ? 'Selected' : 'Not selected'
            onClicked: choicesRow.animation ? controller.stateService.setPaperAnimation(key) : controller.stateService.setThreadEnd(key)
            Canvas {
              visible: !choicesRow.animation
              x: 5; y: 1; width: 26; height: 20
              readonly property var tokens: choice.controller.shibumiTokens
              readonly property color cord: tokens?.cord ?? choice.foreground
              onCordChanged: requestPaint()
              onPaint: tokens?.drawThreadSample?.(getContext('2d'), width, choice.key)
            }
          }
        }
      }
    }
  }

  component Swatches: Grid {
    id: strip
    required property string title
    required property string current
    signal chosen(string key)
    property string resetLabel: ''
    readonly property alias count: choices.count
    readonly property real tileWidth: (width - columnSpacing * (columns - 1)) / columns
    readonly property int tileHeight: Commons.Style.space(26)
    readonly property real labelSize: Commons.Style.font.caption * root.uiScale
    width: parent.width
    columns: root.colorOptions.length + (resetLabel ? 1 : 0)
    columnSpacing: Commons.Style.space(6)
    Loader {
      active: !!strip.resetLabel
      visible: active
      sourceComponent: CompactSettingChoice {
        label: strip.resetLabel; width: strip.tileWidth
        Accessible.name: strip.title + ' ' + label
        controller: root.controller; foreground: root.foreground; accent: root.accent
        horizontalPadding: 0; controlHeight: strip.tileHeight; fontSize: strip.labelSize
        selected: !strip.current
        border.width: activeFocus ? 2 : 1
        onClicked: strip.chosen('')
      }
    }
    Repeater {
      id: choices
      model: root.showAccent ? root.colorOptions : []

      delegate: Rectangle {
        id: swatch
        required property var modelData
        readonly property bool selected: strip.current === modelData.value
        readonly property color ink: root.controller.contrastColor(swatch.modelData.value)
        function choose() { strip.chosen(modelData.value) }
        readonly property bool hovered: swatchMouse.containsMouse
        width: strip.tileWidth
        height: strip.tileHeight
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: strip.title + ' ' + swatch.modelData.label
        radius: root.controller.controlRadius
        color: root.controller.paperLift ? root.controller.stateService.paletteColor(modelData.value)
          : root.controller.accentColor(modelData.value)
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
          font.pixelSize: strip.labelSize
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
    opacity: root.controller.labelOpacity(0.54)
    font.family: root.controller.marketFont
    font.pixelSize: Commons.Style.font.caption * root.uiScale
    font.weight: Font.DemiBold
    font.letterSpacing: 1
  }
}
