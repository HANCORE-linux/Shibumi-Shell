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
  property bool stacked: false
  property bool showAccent: true
  readonly property bool paper: controller.barPresentation.shellStyle === "paper"
  readonly property string surface: (controller.bar?.surface ?? controller.bar?.barConfig?.background) === "glassy" ? "glass"
    : !paper && controller.bar?.visualTokens?.clearRequested ? "clear" : "opaque"
  readonly property var switches: {
    const options = [{ key: "border", label: "Border", detail: "Outline the bar" }]
    if (v2Active && !paper)
      options.push({ key: "panelBorder", label: "Panels", detail: controller.activeFamily === "v3" ? "Outline panels and tags" : "Outline connected panels and tooltips" })
    if (!v2Active || controller.barPresentation.shellStyle !== "notch")
      options.push({ key: "shadow", label: "Shadow", detail: "Soft depth behind the bar" })
    return options
  }
  readonly property var effectOptions: {
    const options = [{ key: "opaque", label: "Opaque", detail: "Solid bar and panels" },
      { key: "glass", label: "Glass", detail: "Blur the desktop behind the bar and panels" }]
    if (!paper) options.push({ key: "clear", label: "Clear", detail: "Only the signs, straight on the wallpaper" })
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
    switchRepeater.count === (showSurface ? switches.length : 0)
    && effectRepeater.count === (showSurface ? effectOptions.length : 0)
    && radiusRepeater.count === (showSurface ? radiusOptions.length : 0)
    && colorRepeater.count === (showAccent ? colorOptions.length : 0)

  width: parent ? parent.width : 1
  spacing: Commons.Style.space(8)

  Item {
    visible: root.showSurface
    width: parent.width
    height: title.height + (root.stacked ? toggles.height : 0)
    SectionLabel { id: title; text: "BAR SURFACE" }
    Row {
      id: toggles
      anchors.right: parent.right; anchors.bottom: parent.bottom
      anchors.bottomMargin: -root.spacing
      height: Math.max(24, title.height + 2 * root.spacing)
      spacing: Commons.Style.space(8)
      // Break with Position & Layout; fit the signs in the remaining space until then.
      transform: Scale {
        readonly property real available: root.width - (root.stacked ? 0 : title.width + Commons.Style.space(4))
        origin.x: toggles.width
        xScale: Math.min(1, Math.max(0, available) / Math.max(1, toggles.width))
      }
      Repeater {
        id: switchRepeater
        model: root.showSurface ? root.switches : []
        delegate: WordAction {
          id: toggle
          required property var modelData
          readonly property string effectKey: modelData.key
          readonly property bool shadow: effectKey === "shadow"
          readonly property string setting: shadow && root.controller.activeFamily === "v2" ? "v2Shadow" : effectKey
          readonly property bool selected: root.controller.barPresentation[setting] ?? (setting !== "shadow")
          page: root
          text: modelData.label
          font.pixelSize: Commons.Style.font.bodySmall * root.uiScale
          prefix: sign.width + Commons.Style.space(5)
          enabled: shadow ? root.surface === "opaque"
            : effectKey !== "border" || root.surface !== "clear" || !root.v2Active
          opacity: enabled ? 1 : root.controller.labelOpacity(.4)
          Accessible.role: Accessible.CheckBox
          Accessible.name: text
          Accessible.description: modelData.detail
          Accessible.checkable: true
          Accessible.checked: selected
          onClicked: root.controller.setBarPresentation(setting, !selected)

          Rectangle {
            id: sign
            readonly property bool panel: toggle.effectKey === "panelBorder"
            readonly property color tone: toggle.selected ? root.accent : Commons.Util.alpha(root.foreground, .55)
            x: Commons.Style.space(2); anchors.verticalCenter: parent.verticalCenter
            width: Commons.Style.space(panel ? 10 : toggle.shadow ? 13 : 15)
            height: Commons.Style.space(panel ? 9 : toggle.shadow ? 5 : 7)
            radius: panel ? Commons.Style.space(2) : height / 2
            color: toggle.shadow ? tone : "transparent"
            border.width: toggle.shadow ? 0 : 1; border.color: tone
            Rectangle {
              visible: toggle.shadow; z: -1
              x: Commons.Style.space(2); y: Commons.Style.space(3)
              width: sign.width; height: sign.height; radius: sign.radius
              color: Commons.Util.alpha(sign.tone, .38)
            }
          }
        }
      }
    }
  }

  Row {
    id: effectRow
    width: parent.width
    // A stacked V2 heading leaves the height of the Top/Bottom buttons.
    height: Commons.Style.space(root.stacked && root.controller.activeFamily === "v2" ? 30 : 52)
    spacing: Commons.Style.space(6)
    visible: root.showSurface

    Repeater {
      id: effectRepeater
      model: root.showSurface ? root.effectOptions : []

      delegate: SurfaceEffectChoice {
        required property var modelData
        height: effectRow.height
        width: (effectRow.width - effectRow.spacing * (root.effectOptions.length - 1))
          / root.effectOptions.length
        controller: root.controller
        effectKey: modelData.key
        label: modelData.label
        detail: modelData.detail
        foreground: root.foreground
        accent: root.accent
        uiScale: root.uiScale
        selected: effectKey === root.surface
        onClicked: {
          if (selected) return
          if (effectKey === "clear") root.controller.bar.setBarBackground(false, true)
          else root.controller.bar.setBarBackground(effectKey === "glass")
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

  readonly property bool side: showAccent && (paper || controller.barPresentation.shellStyle === 'light')
  property int part: 0
  onVisibleChanged: if (!visible) part = 0
  readonly property var parts: ['Everything', 'Highlights', 'Signs', paper ? 'Thread' : 'Frames']
  SectionLabel { visible: root.showAccent && !root.side; text: "BAR ACCENT" }
  Item {
    visible: root.side
    width: parent.width; height: Commons.Style.space(20)
    SectionLabel { text: 'COLOR'; anchors.verticalCenter: parent.verticalCenter }
    Row {
      id: targets
      x: parent.width * .13; height: parent.height; spacing: Commons.Style.space(16)
      Repeater {
        model: root.side ? 4 : 0
        Text {
          id: target
          required property int index
          readonly property bool selected: root.part === index
          function activate() { root.part = index }
          height: parent.height; verticalAlignment: Text.AlignVCenter
          text: root.parts[index]; color: selected ? root.accent : root.foreground
          opacity: selected || tap.containsMouse || activeFocus ? 1 : .62
          font.family: root.controller.marketFont; font.pixelSize: Math.min(Commons.Style.font.bodySmall * root.uiScale, root.width / 42)
          activeFocusOnTab: true
          Accessible.role: Accessible.RadioButton
          Accessible.name: 'Color: ' + text
          Accessible.checkable: true
          Accessible.checked: selected
          Accessible.onPressAction: activate()
          Keys.onReturnPressed: activate()
          Keys.onEnterPressed: activate()
          Keys.onSpacePressed: activate()
          Keys.onRightPressed: nextItemInFocusChain(true).forceActiveFocus(Qt.TabFocusReason)
          Keys.onLeftPressed: nextItemInFocusChain(false).forceActiveFocus(Qt.BacktabFocusReason)
          Rectangle { visible: target.selected; width: parent.width; height: 2; anchors.bottom: parent.bottom; color: root.accent }
          Rectangle { visible: target.activeFocus; anchors.fill: parent; anchors.margins: -2; color: 'transparent'; border.color: root.foreground; radius: 3 }
          MouseArea { id: tap; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: target.activate() }
        }
      }
    }
    Text {
      anchors.left: targets.right; anchors.leftMargin: targets.spacing; anchors.right: parent.right
      height: parent.height; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignRight
      text: ['One color for the whole bar', 'Menu, workspace, hover and panels', 'Icons and text',
        root.paper ? 'The thread behind the strips' : 'The light around each island'][root.part]
      color: root.foreground; opacity: .54; font.family: root.controller.marketFont
      font.pixelSize: Commons.Style.font.caption * root.uiScale; fontSizeMode: Text.HorizontalFit
    }
  }

  Swatches {
    id: colorRepeater
    visible: root.showAccent
    readonly property int part: root.side ? root.part : 1
    title: root.side ? root.parts[part] : 'Bar accent'
    resetLabel: part === 1 || (part === 3 && root.paper) ? '' : 'Theme'
    current: {
      const c = root.controller.requestedStateConfig, accent = c.presentation?.accent || 'color01'
      if (part === 1) return accent
      const sign = c.v3SignColor || '', saved = root.paper ? c.v3Thread : c.v3FrameColor
      const last = saved || (root.paper ? accent : '')
      if (part === 2) return sign
      if (part === 3) return last
      if (!sign && !saved && accent === 'color01') return ''
      return accent === sign && sign === last ? sign : 'mixed'
    }
    onChosen: key => {
      const state = root.controller.stateService
      if (part === 0) state.setBarColors(key, root.paper)
      else if (part === 1) root.controller.setBarPresentation('accent', key)
      else if (part === 2) state.setSignColor(key)
      else if (root.paper) state.setThreadColor(key)
      else state.setFrameColor(key)
    }
  }

  Loader {
    width: parent.width
    active: root.showAccent && root.paper
    visible: active
    sourceComponent: Column {
      spacing: root.spacing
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
        Accessible.onPressAction: clicked()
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
        Accessible.onPressAction: choose()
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
