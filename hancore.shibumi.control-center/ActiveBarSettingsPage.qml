pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons as Commons
import "../hancore.shibumi.state/lib/presentation" as Presentation

Column {
  id: root

  required property var controller
  property real uiScale: 1
  property color foreground: Commons.Color.menu.text
  property color accent: Commons.Color.menu.selectedText
  property bool motionActive: false
  property bool motionDetailOpen: false
  signal revealRequested(Item item)

  readonly property var monitorNames: shibumiActive && mainSettingsVisible
    ? controller.bar?.monitorNames || [] : []
  readonly property var selectedMonitors: monitorNames.filter(name =>
    controller.requestedStateConfig.presentation?.monitors?.includes(name))
  function toggleMonitor(name) {
    const next = selectedMonitors.includes(name)
      ? selectedMonitors.filter(n => n !== name) : selectedMonitors.concat(name)
    controller.setBarPresentation("monitors", !name || next.length === monitorNames.length ? [] : next)
  }
  readonly property bool shibumiActive:
    controller.activeShell === "shibumi"
  readonly property bool v2Active:
    shibumiActive && controller.v2LayoutActive === true
  readonly property bool side: activeVariant === "v3"
  readonly property bool paper: side && activeStyle === 'paper'
  readonly property string activeLabel: !shibumiActive
    ? "OMARCHY" : activeVariant.toUpperCase()
  readonly property string activeStyle: String(
    controller.barPresentation.shellStyle || "shibumi")
  readonly property string activeDetail: !shibumiActive
    ? "Stock Omarchy bar"
    : !mainSettingsVisible ? (side ? "Light" : "V1") + " · gap animations"
    : paper ? "Paper · strips, thread and layout"
    : side ? controller.sideName + " · side and layout"
    : v2Active
      ? activeStyle.charAt(0).toUpperCase() + activeStyle.slice(1)
        + " · slots and dividers"
      : "Split islands, slots and layout"
  readonly property string activeVariant: controller.activeFamily || (v2Active ? "v2" : "v1")
  readonly property bool activeLayoutProtected: controller.layoutProtection[activeVariant] === true
  readonly property var shellStyleOptions: [
    {
      value: "shibumi", label: "V1 · Islands",
      detail: "Split rounded groups"
    },
    {
      value: "full", label: "V2 · Full",
      detail: "Edge to edge"
    },
    {
      value: "fit", label: "V2 · Fit",
      detail: "Inset rounded frame"
    },
    {
      value: "dock", label: "V2 · Dock",
      detail: "Open desktop edge"
    },
    {
      value: "notch", label: "V2 · Notch",
      detail: "Flowing shoulders"
    }
  ]
  readonly property var visibleShellStyleOptions: side
    ? [{ value: "light", label: "V3 · Light", detail: "Strokes of light" },
       { value: "paper", label: "V3 · Paper", detail: "Strips on a thread" }] : v2Active
    ? shellStyleOptions.slice(1) : [shellStyleOptions[0]]
  readonly property int surfaceEffectOptionCount:
    barSurfaceSettings.effectOptions.length
  readonly property int surfaceEffectPreviewCount:
    barSurfaceSettings.previewEffectOptionCount
  readonly property int surfaceRadiusOptionCount:
    barSurfaceSettings.radiusOptions.length
  readonly property int splitActionPreviewCount:
    v1SplitChoiceRow.visible ? 2 : 0
  readonly property bool childRouteAvailable:
    shibumiActive && (side ? activeStyle === 'light' : !v2Active)
  readonly property string childRouteLabel: "Gap Animations"
  readonly property bool mainSettingsVisible: !motionDetailOpen || !childRouteAvailable
  readonly property var reactorOptions: [
    { value: 0, label: "Off" },
    { value: 9, label: "Pulse" },
    { value: 10, label: "Pulse 2" },
    { value: 3, label: "Bolt" },
    { value: 4, label: "Bolt 2" },
    { value: 5, label: "Bond" },
    { value: 1, label: "String" },
    { value: 2, label: "Stitch" },
    { value: 6, label: "Aurora" }
  ].concat(side ? [] : [{ value: 7, label: "Reactor" }, { value: 8, label: "Quotes" }])
  readonly property bool ready:
    shellStyleRepeater.count === visibleShellStyleOptions.length
    && reactorRepeater.count === (mainSettingsVisible ? 0 : reactorOptions.length)
    && barSurfaceSettings.ready && barAccentSettings.ready

  width: parent ? parent.width : 1
  spacing: Commons.Style.space(10)

  onActiveStyleChanged: confirmation.stop()
  onActiveVariantChanged: confirmation.stop()
  onMotionActiveChanged: if (!motionActive) confirmation.stop()

  Rectangle {
    width: parent.width
    height: Commons.Style.space(62)
    radius: root.controller.controlRadius
    color: Commons.Util.alpha(root.accent, 0.09)
    border.width: root.controller.controlBorderWidth
    border.color: Commons.Util.alpha(root.accent, 0.52)

    Column {
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      anchors.leftMargin: Commons.Style.space(12)
      anchors.rightMargin: monitors.visible ? parent.width / 2 : Commons.Style.space(12)
      spacing: Commons.Style.space(3)

      Text {
        text: root.activeLabel + " ACTIVE"
        color: root.foreground
        font.family: root.controller.marketFont
        font.pixelSize: Commons.Style.space(20) * root.uiScale
        font.weight: Font.DemiBold
      }

      Text {
        width: parent.width
        text: root.activeDetail
        color: root.foreground
        opacity: root.controller.labelOpacity(.48)
        elide: Text.ElideRight
        font.family: root.controller.marketFont
        font.pixelSize: Commons.Style.font.caption * root.uiScale
      }
    }

    Column {
      id: monitors
      visible: root.monitorNames.length > 1
      anchors.right: parent.right
      anchors.rightMargin: Commons.Style.space(12)
      anchors.verticalCenter: parent.verticalCenter
      width: barSurfaceSettings.width - anchors.rightMargin
      spacing: Commons.Style.space(6)
      SectionLabel { text: "SHOW BAR ON" }
      Row {
        id: monitorRow
        width: parent.width
        spacing: Commons.Style.space(6)
        readonly property real unit: (width - spacing * root.monitorNames.length)
          / root.monitorNames.reduce((sum, name) => sum + Math.max(4, name.length + 1), 4)
        Repeater {
          model: monitors.visible ? [""].concat(root.monitorNames) : []
          CompactSettingChoice {
            required property string modelData
            width: monitorRow.unit * Math.max(4, modelData.length + 1)
            fontSize: Commons.Style.font.caption * root.uiScale
            horizontalPadding: Commons.Style.space(3)
            controller: root.controller
            label: modelData || "All"
            selected: modelData ? root.selectedMonitors.includes(modelData) : !root.selectedMonitors.length
            controlHeight: Commons.Style.space(28)
            foreground: root.foreground
            accent: root.accent
            uiScale: root.uiScale
            onClicked: root.toggleMonitor(modelData)
          }
        }
      }
    }
  }

  Row {
    id: primaryControlRow
    width: parent.width
    visible: root.mainSettingsVisible
    spacing: Commons.Style.space(8)

    Column {
      width: root.shibumiActive
        ? (primaryControlRow.width - primaryControlRow.spacing) / 2
        : primaryControlRow.width
      spacing: Commons.Style.space(8)

      Item {
        width: parent.width
        height: title.height + (actions.visible && actions.spare < actions.gap ? actions.height : 0)
        SectionLabel { id: title; text: "POSITION & LAYOUT" }
        Row {
          id: actions
          visible: root.shibumiActive
          anchors.right: parent.right
          anchors.rightMargin: Math.min(Commons.Style.space(14), Math.max(0, spare - gap))
          anchors.bottom: parent.bottom
          anchors.bottomMargin: -Commons.Style.space(8)
          height: title.height + Commons.Style.space(8) * 2
          spacing: Commons.Style.space(8)
          readonly property real gap: Commons.Style.space(4)
          // Measure without the symbol, independent of its visibility and the confirmation state.
          readonly property real spare: parent.width - title.width - edit.width - lock.wordWidth - spacing
            - (root.activeLayoutProtected ? status.width + gap : restore.width + spacing)

          WordAction {
            id: edit
            text: "Edit"
            Accessible.name: root.v2Active ? "Edit layout" : "Edit slots"
            Accessible.description: !root.v2Active ? "Add, move and drag"
              : root.paper ? "Move, split and cut" : root.side ? "Drag signs to move" : "Add slots, dividers and drag"
            onClicked: root.controller.beginBarEditing()
          }
          WordAction {
            id: restore
            visible: !root.activeLayoutProtected
            text: confirmation.running ? "Restore?" : "Restore"
            width: Math.ceil(longest.advanceWidth) + actions.gap
            TextMetrics { id: longest; font: restore.font; text: "Restore?" }
            Accessible.name: confirmation.running ? "Confirm restore layout" : "Restore layout"
            Accessible.description: (!root.v2Active ? "Reset slots and splits"
              : root.side ? "Reset order and gaps" : "Reset slots and dividers") + ". Cannot be undone."
            onActiveFocusChanged: if (!activeFocus) confirmation.stop()
            onVisibleChanged: if (!visible) confirmation.stop()
            onClicked: {
              if (!visible || !root.motionActive || root.activeLayoutProtected) return
              if (!confirmation.running) return confirmation.start()
              confirmation.stop()
              root.controller.resetBarLayout()
            }
            Timer { id: confirmation; interval: 3000 }
            // Some tiles handle clicks without taking focus. Observe, never grab, their presses.
            Item {
              parent: root.controller.focusTarget ?? restore
              anchors.fill: parent
              z: 1
              visible: confirmation.running
              PointHandler {
                acceptedButtons: Qt.AllButtons
                onActiveChanged: if (active && !restore.contains(restore.mapFromItem(parent, point.position)))
                  confirmation.stop()
              }
            }
          }
          WordAction {
            id: lock
            text: root.activeLayoutProtected ? "Unlock" : "Lock"
            Accessible.name: root.activeLayoutProtected ? "Unlock " + root.activeLabel + " layout"
              : !root.v2Active ? "Lock V1 layout" : root.side ? "Lock layout" : "Lock V2 layout"
            Accessible.description: root.activeLayoutProtected
              ? !root.v2Active ? "Locked; use Edit slots to change splits"
                : "Locked; use Edit layout to change " + (root.side ? "gaps" : "dividers")
              : !root.v2Active ? "Direct V1 split changes are allowed"
                : root.side ? "Direct gap changes are allowed" : "Direct V2 divider changes are allowed"
            onClicked: root.controller.setLayoutProtection(root.activeVariant, !root.activeLayoutProtected)
            prefix: (symbol.visible ? symbol.width + actions.gap : 0)
              + (status.visible ? status.width + actions.gap : 0)
            Presentation.ControlCenterIconText {
              id: symbol
              visible: actions.spare >= width + actions.gap * 2 + Commons.Style.space(14)
              x: actions.gap / 2
              anchors.verticalCenter: parent.verticalCenter
              text: root.activeLayoutProtected && !lock.hovered ? 'lock' : 'lock_open'
              color: root.foreground; opacity: root.activeLayoutProtected || lock.hovered ? 1 : .62
              font.pixelSize: Commons.Style.font.bodySmall * root.uiScale
            }
            SectionLabel {
              id: status
              visible: root.activeLayoutProtected
              x: symbol.x + (symbol.visible ? symbol.width + actions.gap : 0)
              anchors.verticalCenter: parent.verticalCenter
              text: 'Locked'; opacity: 1; font.letterSpacing: 0
            }
          }
        }
      }

      Row {
        id: v1SplitChoiceRow
        width: parent.width
        height: visible ? Commons.Style.space(52) : 0
        spacing: Commons.Style.space(8)
        visible: !root.v2Active
        enabled: !root.activeLayoutProtected
        opacity: enabled ? 1 : .48

        SplitLayoutChoice {
          width: (parent.width - parent.spacing) / 2
          controller: root.controller
          label: "Split all"
          detail: "Create separate islands for every V1 group"
          splitAll: true
          foreground: root.foreground
          accent: root.accent
          uiScale: root.uiScale
          onClicked: root.controller.setAllSplits(true)
        }

        SplitLayoutChoice {
          width: (parent.width - parent.spacing) / 2
          controller: root.controller
          label: "Merge all"
          detail: "Join all V1 groups into one island"
          splitAll: false
          foreground: root.foreground
          accent: root.accent
          uiScale: root.uiScale
          onClicked: root.controller.setAllSplits(false)
        }
      }

      Row {
        width: parent.width
        spacing: Commons.Style.space(8)
        visible: root.side
        enabled: !root.activeLayoutProtected
        opacity: enabled ? 1 : 0.48
        Repeater {
          model: root.paper ? ["Merge all", "Split all", "Cut all"] : root.side ? ["Merge all", "Floating", "Split all"] : []
          delegate: SplitLayoutChoice {
            required property int index
            required property string modelData
            width: (parent.width - 2 * parent.spacing) / 3
            controller: root.controller
            label: modelData
            detail: root.paper ? ["Join signs within each block", "Hang each sign on the thread", "Give each sign its own loop"][index]
              : ["One full-height bar", "One floating capsule", "Separate islands"][index]
            paperGap: root.paper ? index : -1
            lightForm: root.paper ? '' : ['flush', 'floating', 'split'][index]
            splitAll: false
            foreground: root.foreground
            accent: root.accent
            uiScale: root.uiScale
            onClicked: root.paper ? root.controller.stateService.setAllPaperGaps(index)
              : root.controller.stateService.setLightGap('', lightForm !== 'split', lightForm)
          }
        }
      }

      Row {
        id: positionChoiceRow
        width: parent.width
        height: Commons.Style.space(30)
        spacing: Commons.Style.space(root.paper ? 4 : 8)
        readonly property real choiceWidth: root.paper ? (width - 6 * spacing) / 5 : (width - spacing) / 2

        CompactSettingChoice {
          width: positionChoiceRow.choiceWidth
          controller: root.controller
          label: root.side ? "Left" : "Top"
          selected: root.controller.barPosition !== (root.side ? "right" : "bottom")
          controlHeight: positionChoiceRow.height
          foreground: root.foreground
          accent: root.accent
          uiScale: root.uiScale
          onClicked: if (!selected) root.controller.setBarPosition(root.side ? "left" : "top")
        }

        CompactSettingChoice {
          width: positionChoiceRow.choiceWidth
          controller: root.controller
          label: root.side ? "Right" : "Bottom"
          selected: root.controller.barPosition === (root.side ? "right" : "bottom")
          controlHeight: positionChoiceRow.height
          foreground: root.foreground
          accent: root.accent
          uiScale: root.uiScale
          onClicked: if (!selected) root.controller.setBarPosition(root.side ? "right" : "bottom")
        }

        Item { visible: root.paper; width: parent.spacing; height: 1 }
        Repeater {
          model: root.paper ? ['Theme', 'Light', 'Dark'] : []
          delegate: CompactSettingChoice {
            required property string modelData
            width: positionChoiceRow.choiceWidth
            controller: root.controller
            label: modelData
            horizontalPadding: 2
            controlHeight: positionChoiceRow.height
            foreground: root.foreground
            accent: root.accent
            uiScale: root.uiScale
            selected: (controller.requestedStateConfig.v3PaperColor || 'theme') === label.toLowerCase()
            onClicked: if (!selected) controller.stateService.setPaperColor(label.toLowerCase())
          }
        }
      }
    }

    BarSurfaceSettings {
      id: barSurfaceSettings
      width: (primaryControlRow.width - primaryControlRow.spacing) / 2
      visible: root.shibumiActive
      controller: root.controller
      v2Active: root.v2Active
      showSurface: true
      showAccent: false
      foreground: root.foreground
      accent: root.accent
      uiScale: root.uiScale
    }
  }

  Column {
    width: parent.width
    spacing: Commons.Style.space(8)
    visible: root.shibumiActive && root.mainSettingsVisible

    SectionLabel { text: "BAR FORM" }

    Flow {
      id: styleFlow
      width: parent.width
      spacing: Commons.Style.space(7)

      Repeater {
        id: shellStyleRepeater
        model: root.visibleShellStyleOptions

        delegate: BarStylePreviewCard {
          required property var modelData
          width: root.v2Active
            ? (styleFlow.width - styleFlow.spacing) / 2
            : styleFlow.width
          controller: root.controller
          styleValue: modelData.value
          label: modelData.label
          detail: modelData.detail
          foreground: root.foreground
          accent: root.accent
          uiScale: root.uiScale
          onChosen: function(styleValue) {
            root.controller.setBarPresentation("shellStyle", styleValue)
          }
        }
      }
    }
  }

  BarSurfaceSettings {
    id: barAccentSettings
    width: parent.width
    visible: root.shibumiActive && root.mainSettingsVisible
    controller: root.controller
    v2Active: root.v2Active
    showSurface: false
    showAccent: true
    foreground: root.foreground
    accent: root.accent
    uiScale: root.uiScale
  }

  Loader {
    width: parent.width
    active: barAccentSettings.visible && root.activeStyle === 'light'
    visible: active
    sourceComponent: FrameSettings { page: root }
  }

  Column {
    width: parent.width
    spacing: Commons.Style.space(8)
    visible: !root.mainSettingsVisible

    SectionLabel { text: "GAP ANIMATIONS" }

    Text {
      width: parent.width
      text: "Only the selected or hovered preview moves."
        + (root.side ? "" : " Reactor and Quotes respond to live events.")
      color: root.foreground
      opacity: 0.48
      wrapMode: Text.WordWrap
      font.family: root.controller.marketFont
      font.pixelSize: Commons.Style.font.caption * root.uiScale
    }

    Grid {
      id: reactorGrid
      width: parent.width
      columns: 3
      columnSpacing: Commons.Style.space(7)
      rowSpacing: Commons.Style.space(7)

      Repeater {
        id: reactorRepeater
        model: root.mainSettingsVisible ? [] : root.reactorOptions

        delegate: GapAnimationChoice {
          required property var modelData
          width: (reactorGrid.width - reactorGrid.columnSpacing * 2) / 3
          controller: root.controller
          mode: modelData.value
          label: modelData.label
          selected: (root.side ? root.controller.requestedStateConfig.v3LightEffect ?? 0
            : root.controller.reactorMode) === modelData.value
          motionEnabled: root.motionActive && reactorGrid.visible
          foreground: root.foreground
          accent: root.accent
          onClicked: root.side ? root.controller.stateService.setLightEffect(mode) : root.controller.setReactorMode(mode)
        }
      }
    }
  }

  component SectionLabel: Text {
    color: root.foreground
    opacity: root.controller.labelOpacity(.54)
    font.family: root.controller.marketFont
    font.pixelSize: Commons.Style.font.caption * root.uiScale
    font.weight: Font.DemiBold
    font.letterSpacing: 1
  }

  component GapAnimationChoice: Rectangle {
    id: gapChoice

    required property var controller
    property int mode: 0
    property string label: ""
    property bool selected: false
    property bool motionEnabled: false
    property color foreground: "white"
    property color accent: "white"
    readonly property bool previewRunning:
      motionEnabled && (selected || previewPointer.containsMouse)
    signal clicked()

    height: Commons.Style.space(82)
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: label + " gap animation"
    Accessible.description: selected ? "Selected" : "Not selected"
    radius: controller.controlRadius
    color: selected || previewPointer.containsMouse
      ? controller.controlHoverFillColor : controller.controlFillColor
    border.width: selected || activeFocus
      ? Math.max(1, controller.controlBorderWidth)
      : controller.controlBorderWidth
    border.color: selected ? accent : activeFocus
      ? foreground : previewPointer.containsMouse
        ? controller.controlHoverBorderColor : controller.controlBorderColor

    Item {
      id: sample
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.margins: Commons.Style.space(10)
      height: 30
      readonly property bool lettering: gapChoice.mode === 7 || gapChoice.mode === 8
      Repeater {
        model: 2
        delegate: Rectangle {
          required property int index
          width: sample.width * (sample.lettering ? .26 : .33)
          x: index ? sample.width-width : 0
          height: sample.height; radius: height/2
          color: gapChoice.controller.marketPanelRaised
          border.width: 1; border.color: gapChoice.controller.controlBorderColor
        }
      }
      Loader {
        anchors.fill: parent
        readonly property int effect: gapChoice.mode
        readonly property bool moving: gapChoice.previewRunning
        active: effect !== 0 && !sample.lettering
        sourceComponent: gapChoice.controller.shibumiTokens?.gapPreview ?? null
      }
      Loader {
        anchors.centerIn: parent
        active: sample.lettering
        sourceComponent: Text {
          text: gapChoice.mode === 7 ? 'EVENT' : '“  ”'
          font.family: gapChoice.controller.marketFont
          font.pixelSize: 10
          color: gapChoice.foreground
          Rectangle {
            y: parent.height+1; height: 1; width: parent.width
            color: gapChoice.accent
            transformOrigin: Item.Left
            scale: .56
            NumberAnimation on scale {
              running: gapChoice.previewRunning; loops: Animation.Infinite
              from: 0; to: 1; duration: 2600
            }
          }
        }
      }
    }

    Text {
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.bottom: parent.bottom
      anchors.bottomMargin: Commons.Style.space(8)
      text: gapChoice.label
      color: gapChoice.selected ? gapChoice.accent : gapChoice.foreground
      opacity: gapChoice.selected || previewPointer.containsMouse
        || gapChoice.activeFocus ? 1 : 0.64
      horizontalAlignment: Text.AlignHCenter
      elide: Text.ElideRight
      font.family: gapChoice.controller.marketFont
      font.pixelSize: Commons.Style.font.caption * root.uiScale
      font.weight: gapChoice.selected ? Font.DemiBold : Font.Medium
    }

    MouseArea {
      id: previewPointer
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: {
        gapChoice.forceActiveFocus()
        gapChoice.clicked()
      }
    }

    Keys.onReturnPressed: gapChoice.clicked()
    Keys.onEnterPressed: gapChoice.clicked()
    Keys.onSpacePressed: gapChoice.clicked()
  }

  component WordAction: Item {
    id: action
    property alias text: caption.text
    property alias font: caption.font
    property real prefix: 0
    readonly property real wordWidth: caption.implicitWidth + Commons.Style.space(4)
    readonly property bool hovered: pointer.containsMouse
    signal clicked()

    width: wordWidth + prefix
    height: parent.height
    Rectangle {
      anchors.fill: parent; anchors.topMargin: Commons.Style.space(6); anchors.bottomMargin: anchors.topMargin
      visible: action.activeFocus; color: 'transparent'; border.color: root.foreground; radius: 3
    }
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.onPressAction: activate()
    function activate() {
      if (!visible || !enabled) return
      forceActiveFocus()
      clicked()
    }
    Keys.onPressed: event => {
      if (![Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key)) return
      event.accepted = true
      if (!event.isAutoRepeat) activate()
    }
    SectionLabel {
      id: caption
      anchors.centerIn: parent
      anchors.horizontalCenterOffset: action.prefix / 2
      font.underline: true; font.weight: Font.Normal; font.letterSpacing: 0
      opacity: action.hovered || action.activeFocus ? 1 : .62
    }
    MouseArea {
      id: pointer
      anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
      onClicked: action.activate()
    }
  }
}
