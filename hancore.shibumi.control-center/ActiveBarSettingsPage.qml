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
    : paper ? "Paper · strips, thread and layout"
    : side ? controller.sideName + " · side and layout"
    : motionDetailOpen && !v2Active
      ? "Nine direct previews for V1 animated gaps"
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
  readonly property int layoutActionCount:
    shibumiActive && mainSettingsVisible ? 3 : 0
  readonly property real layoutActionControlWidth: side ? v2RestoreAction.width : v2Active
    ? v2EditAction.width : v1EditAction.width
  readonly property bool layoutActionLabelsFit: v2Active || side
    ? v2EditAction.labelFits && v2LockToggle.labelFits
      && v2RestoreAction.labelFits
    : v1EditAction.labelFits && v1LockToggle.labelFits
      && v1RestoreAction.labelFits
  readonly property bool childRouteAvailable:
    shibumiActive && !v2Active
  readonly property string childRouteLabel: "Gap Animations"
  readonly property bool mainSettingsVisible:
    !motionDetailOpen || v2Active
  readonly property var reactorOptions: [
    { value: 0, label: "Off" },
    { value: 1, label: "Stream" },
    { value: 5, label: "Stream 2" },
    { value: 7, label: "Reactor" },
    { value: 2, label: "Surge" },
    { value: 6, label: "Surge 2" },
    { value: 8, label: "Quotes" },
    { value: 3, label: "Bolt" },
    { value: 4, label: "Bolt 2" }
  ]
  readonly property bool ready:
    shellStyleRepeater.count === visibleShellStyleOptions.length
    && reactorRepeater.count === reactorOptions.length
    && barSurfaceSettings.ready && barAccentSettings.ready

  width: parent ? parent.width : 1
  spacing: Commons.Style.space(10)

  function toggleActiveLayoutProtection() {
    return shibumiActive
      && controller.setLayoutProtection(
        activeVariant, !activeLayoutProtected)
  }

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
        width: parent.width; height: title.height
        SectionLabel {
          id: title
          width: parent.width - unlock.width
          elide: Text.ElideRight
          text: root.v2Active && !root.side ? "POSITION" : "POSITION & LAYOUT"
        }
        Loader {
          id: unlock
          anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
          active: root.shibumiActive && root.activeLayoutProtected
          sourceComponent: Item {
            id: hint
            implicitWidth: caption.width; implicitHeight: caption.height
            activeFocusOnTab: true
            Accessible.role: Accessible.Button
            Accessible.name: 'Unlock ' + root.activeLabel + ' layout'
            Accessible.onPressAction: unlockLayout()
            function unlockLayout() { root.controller.setLayoutProtection(root.activeVariant, false) }
            Keys.onReturnPressed: unlockLayout()
            Keys.onEnterPressed: unlockLayout()
            Keys.onSpacePressed: unlockLayout()
            Row {
              id: caption
              spacing: Commons.Style.space(4)
              Presentation.ControlCenterIconText {
                text: pointer.containsMouse ? 'lock_open' : 'lock'
                color: root.foreground; font.pixelSize: Commons.Style.font.bodySmall * root.uiScale
                anchors.verticalCenter: parent.verticalCenter
              }
              SectionLabel { text: 'Locked'; opacity: 1; font.letterSpacing: 0 }
              SectionLabel {
                text: 'Unlock'; font.underline: true; font.weight: Font.Normal; font.letterSpacing: 0
                opacity: pointer.containsMouse || hint.activeFocus ? 1 : .62
              }
            }
            Rectangle {
              anchors.fill: parent; anchors.margins: -2; visible: hint.activeFocus
              color: 'transparent'; border.color: root.foreground; radius: 3
            }
            MouseArea {
              id: pointer
              anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
              onClicked: hint.unlockLayout()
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
    visible: root.shibumiActive && !root.v2Active
      && root.mainSettingsVisible

    SectionLabel { text: "V1 LAYOUT" }

    Row {
      width: parent.width
      height: Commons.Style.space(50)
      spacing: Commons.Style.space(7)

      ActionCard {
        id: v1EditAction
        width: (parent.width - parent.spacing * 2) / 3
        controller: root.controller
        glyph: "view_column"
        label: "Edit slots"
        detail: "Add, move and drag"
        foreground: root.foreground
        accent: root.accent
        onClicked: root.controller.beginBarEditing()
      }

      LayoutProtectionToggle {
        id: v1LockToggle
        width: (parent.width - parent.spacing * 2) / 3
        controller: root.controller
        label: "Lock V1 layout"
        detail: root.activeLayoutProtected
          ? "Edit slots overrides"
          : "Direct splits on"
        accessibleDescription: root.activeLayoutProtected
          ? "Locked; use Edit slots to change splits"
          : "Direct V1 split changes are allowed"
        selected: root.activeLayoutProtected
        foreground: root.foreground
        accent: root.accent
        onClicked: root.toggleActiveLayoutProtection()
      }

      ActionCard {
        id: v1RestoreAction
        enabled: !root.activeLayoutProtected
        opacity: enabled ? 1 : .48
        width: (parent.width - parent.spacing * 2) / 3
        controller: root.controller
        glyph: "restart_alt"
        label: "Restore layout"
        detail: "Reset slots and splits"
        foreground: root.foreground
        accent: root.accent
        onClicked: root.controller.resetBarLayout()
      }
    }
  }

  Column {
    width: parent.width
    spacing: Commons.Style.space(8)
    visible: root.v2Active && root.mainSettingsVisible

    SectionLabel { text: root.side ? "V3 LAYOUT" : "V2 LAYOUT" }

    Row {
      width: parent.width
      height: Commons.Style.space(50)
      spacing: Commons.Style.space(7)

      ActionCard {
        id: v2EditAction
        width: (parent.width - parent.spacing * 2) / 3
        controller: root.controller
        glyph: "splitscreen"
        label: "Edit layout"
        detail: root.paper ? "Move, split and cut" : root.side ? "Drag signs to move" : "Add slots, dividers and drag"
        foreground: root.foreground
        accent: root.accent
        onClicked: root.controller.beginBarEditing()
      }

      LayoutProtectionToggle {
        id: v2LockToggle
        width: (parent.width - parent.spacing * 2) / 3
        controller: root.controller
        label: root.side ? "Lock layout" : "Lock V2 layout"
        detail: root.activeLayoutProtected
          ? "Edit layout overrides"
          : root.side ? "Direct cuts on" : "Direct dividers on"
        accessibleDescription: root.activeLayoutProtected
          ? "Locked; use Edit layout to change " + (root.side ? "gaps" : "dividers")
          : root.side ? "Direct gap changes are allowed" : "Direct V2 divider changes are allowed"
        selected: root.activeLayoutProtected
        foreground: root.foreground
        accent: root.accent
        onClicked: root.toggleActiveLayoutProtection()
      }

      ActionCard {
        id: v2RestoreAction
        enabled: !root.activeLayoutProtected
        opacity: enabled ? 1 : .48
        width: v2EditAction.width
        controller: root.controller
        glyph: "restart_alt"
        label: "Restore layout"
        detail: root.side ? "Reset order and gaps" : "Reset slots and dividers"
        foreground: root.foreground
        accent: root.accent
        onClicked: root.controller.resetBarLayout()
      }
    }
  }

  Column {
    width: parent.width
    spacing: Commons.Style.space(8)
    visible: root.motionDetailOpen && root.shibumiActive && !root.v2Active

    SectionLabel { text: "GAP ANIMATIONS" }

    Text {
      width: parent.width
      text: "Choose one V1 gap renderer directly. Only the selected or "
        + "hovered preview moves; Reactor and Quotes respond to live events."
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
        model: root.reactorOptions

        delegate: GapAnimationChoice {
          required property var modelData
          width: (reactorGrid.width - reactorGrid.columnSpacing * 2) / 3
          controller: root.controller
          mode: modelData.value
          label: modelData.label
          selected: root.controller.reactorMode === modelData.value
          motionEnabled: root.motionActive && reactorGrid.visible
          foreground: root.foreground
          accent: root.accent
          onClicked: root.controller.setReactorMode(modelData.value)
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

    Canvas {
      id: previewCanvas
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.margins: Commons.Style.space(8)
      height: Commons.Style.space(42)
      renderStrategy: Canvas.Threaded

      function repaint() { requestPaint() }

      onPaint: {
        const context = getContext("2d")
        context.reset()
        const cy = height / 2
        const leftEdge = width * 0.37
        const rightEdge = width * 0.63
        const phase = gapChoice.previewRunning
          ? (Date.now() % 2600) / 2600 : 0.56
        const pulse = 0.55 + 0.45 * Math.sin(phase * Math.PI * 2)

        context.fillStyle = gapChoice.controller.marketPanelRaised
        context.fillRect(0, cy - 7, leftEdge, 14)
        context.fillRect(rightEdge, cy - 7, width - rightEdge, 14)

        context.strokeStyle = gapChoice.accent
        context.fillStyle = gapChoice.foreground
        context.lineCap = "round"
        context.lineJoin = "round"

        if (gapChoice.mode === 0) {
          context.globalAlpha = 0.25
          context.lineWidth = 1
          context.beginPath()
          context.moveTo(leftEdge + 5, cy)
          context.lineTo(rightEdge - 5, cy)
          context.stroke()
        } else if (gapChoice.mode === 1 || gapChoice.mode === 5) {
          const travel = gapChoice.mode === 1
            ? phase : Math.min(1, Math.max(0, (phase - 0.12) / 0.72))
          const x = leftEdge + 4 + travel * (rightEdge - leftEdge - 8)
          context.globalAlpha = 0.38
          context.lineWidth = gapChoice.mode === 1 ? 1 : 1.5
          context.beginPath()
          context.moveTo(leftEdge + 3, cy)
          context.lineTo(x, cy)
          context.stroke()
          context.globalAlpha = 0.95
          context.beginPath()
          context.arc(x, cy, gapChoice.mode === 1 ? 2 : 2.6,
            0, Math.PI * 2)
          context.fill()
        } else if (gapChoice.mode === 2 || gapChoice.mode === 6) {
          const approach = Math.min(1, phase * 1.35)
          const middle = width / 2
          const lx = leftEdge + 3 + approach * (middle - leftEdge - 3)
          const rx = rightEdge - 3 - approach * (rightEdge - middle - 3)
          context.globalAlpha = 0.92
          context.beginPath()
          context.arc(lx, cy, 1.8, 0, Math.PI * 2)
          context.arc(rx, cy, 1.8, 0, Math.PI * 2)
          context.fill()
          if (gapChoice.mode === 6 && approach > 0.82) {
            context.globalAlpha = 0.72 * (1 - approach) / 0.18
            context.lineWidth = 1
            for (let shard = 0; shard < 4; shard++) {
              const angle = shard * Math.PI / 2 + phase
              context.beginPath()
              context.moveTo(middle, cy)
              context.lineTo(middle + Math.cos(angle) * 8,
                cy + Math.sin(angle) * 5)
              context.stroke()
            }
          }
        } else if (gapChoice.mode === 3 || gapChoice.mode === 4) {
          context.globalAlpha = gapChoice.mode === 3 ? 0.82 : 0.95 * pulse
          context.lineWidth = gapChoice.mode === 3 ? 1.2 : 1.6
          context.beginPath()
          context.moveTo(leftEdge + 2, cy)
          const segments = gapChoice.mode === 3 ? 8 : 5
          for (let index = 1; index <= segments; index++) {
            const x = leftEdge + 2
              + index / segments * (rightEdge - leftEdge - 4)
            const y = index === segments ? cy
              : cy + Math.sin(index * 4.7 + phase * Math.PI * 2)
                * (gapChoice.mode === 3 ? 3.2 : 6)
            context.lineTo(x, y)
          }
          context.stroke()
        } else {
          context.globalAlpha = 0.88
          context.font = "600 " + Math.round(height * 0.24) + "px "
            + gapChoice.controller.marketFont
          context.textAlign = "center"
          context.textBaseline = "middle"
          context.fillText(gapChoice.mode === 7 ? "EVENT" : "“  ”",
            width / 2, cy)
          context.globalAlpha = 0.34 + pulse * 0.28
          context.fillRect(leftEdge + 4, cy + 8,
            (rightEdge - leftEdge - 8) * phase, 1)
        }
        context.globalAlpha = 1
      }

      onWidthChanged: requestPaint()
      onHeightChanged: requestPaint()
      Component.onCompleted: requestPaint()
    }

    Timer {
      interval: 33
      repeat: true
      running: gapChoice.previewRunning
      onTriggered: previewCanvas.requestPaint()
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
      onContainsMouseChanged: previewCanvas.requestPaint()
    }

    onSelectedChanged: previewCanvas.requestPaint()
    onPreviewRunningChanged: previewCanvas.requestPaint()
    Keys.onReturnPressed: gapChoice.clicked()
    Keys.onEnterPressed: gapChoice.clicked()
    Keys.onSpacePressed: gapChoice.clicked()
  }

  component LayoutProtectionToggle: Rectangle {
    id: layoutToggle

    required property var controller
    property string label: ""
    property string detail: ""
    property string accessibleDescription: detail
    property bool selected: false
    property color foreground: "white"
    property color accent: "white"
    readonly property bool labelFits:
      toggleLabel.implicitWidth <= toggleLabel.width + 0.5
    signal clicked()

    height: Commons.Style.space(50)
    activeFocusOnTab: true
    Accessible.role: Accessible.CheckBox
    Accessible.name: label
    Accessible.description: accessibleDescription
    Accessible.checked: selected
    radius: controller.controlRadius
    color: togglePointer.containsMouse
      ? controller.controlHoverFillColor : controller.controlFillColor
    border.width: controller.controlBorderWidth
    // Selection owns the accent. Keyboard focus stays visible without making
    // an unlocked layout look locked after pointer activation.
    border.color: activeFocus ? foreground : selected
      ? accent : togglePointer.containsMouse
        ? controller.controlHoverBorderColor : controller.controlBorderColor

    Column {
      anchors.left: parent.left
      anchors.right: protectionTrack.left
      anchors.leftMargin: Commons.Style.space(root.side ? 7 : 12)
      anchors.rightMargin: Commons.Style.space(root.side ? 4 : 10)
      anchors.verticalCenter: parent.verticalCenter
      spacing: 0

      Text {
        id: toggleLabel
        width: parent.width
        text: layoutToggle.label
        color: layoutToggle.foreground
        elide: Text.ElideRight
        font.family: layoutToggle.controller.marketFont
        font.pixelSize: Commons.Style.font.bodySmall * root.uiScale
        font.weight: Font.DemiBold
      }

      Text {
        id: toggleDetail
        width: parent.width
        text: layoutToggle.detail
        wrapMode: root.side ? Text.WordWrap : Text.NoWrap
        color: layoutToggle.foreground
        opacity: root.controller.labelOpacity(.42)
        elide: Text.ElideRight
        font.family: layoutToggle.controller.marketFont
        font.pixelSize: Commons.Style.font.caption * root.uiScale
      }
    }

    Rectangle {
      id: protectionTrack
      anchors.right: parent.right
      anchors.rightMargin: Commons.Style.space(10)
      anchors.verticalCenter: parent.verticalCenter
      width: Commons.Style.space(34)
      height: Commons.Style.space(18)
      radius: height / 2
      color: layoutToggle.selected
        ? Commons.Util.alpha(layoutToggle.accent, 0.30)
        : Commons.Util.alpha(layoutToggle.foreground, 0.08)
      border.width: 1
      border.color: layoutToggle.selected
        ? Commons.Util.alpha(layoutToggle.accent, 0.76)
        : layoutToggle.controller.controlBorderColor

      Rectangle {
        width: Commons.Style.space(12)
        height: width
        radius: width / 2
        x: layoutToggle.selected
          ? parent.width - width - Commons.Style.space(3)
          : Commons.Style.space(3)
        anchors.verticalCenter: parent.verticalCenter
        color: layoutToggle.selected
          ? layoutToggle.accent : layoutToggle.foreground
        opacity: layoutToggle.selected ? 1 : 0.58
      }
    }

    MouseArea {
      id: togglePointer
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: {
        layoutToggle.focus = false
        layoutToggle.clicked()
      }
    }

    Keys.onReturnPressed: layoutToggle.clicked()
    Keys.onEnterPressed: layoutToggle.clicked()
    Keys.onSpacePressed: layoutToggle.clicked()
  }

  component ActionCard: Rectangle {
    id: actionCard
    required property var controller
    property string glyph: ""
    property string label: ""
    property string detail: ""
    property color foreground: "white"
    property color accent: "white"
    readonly property bool labelFits:
      actionLabel.implicitWidth <= actionLabel.width + 0.5
    signal clicked()

    height: Commons.Style.space(50)
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.description: detail
    radius: controller.controlRadius
    color: actionPointer.containsMouse
      ? controller.controlHoverFillColor : controller.controlFillColor
    border.width: controller.controlBorderWidth
    border.color: activeFocus ? accent
      : actionPointer.containsMouse
        ? controller.controlHoverBorderColor : controller.controlBorderColor

    Row {
      anchors.fill: parent
      anchors.margins: Commons.Style.space(root.side && actionCard.width < Commons.Style.space(150) ? 5 : 9)
      spacing: Commons.Style.space(8)

      Presentation.ControlCenterIconText {
        anchors.verticalCenter: parent.verticalCenter
        width: Commons.Style.space(20)
        text: actionCard.glyph
        color: actionCard.accent
        horizontalAlignment: Text.AlignHCenter
        font.pixelSize: Commons.Style.font.iconLarge * root.uiScale
        fill: 0
      }

      Column {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - x
        spacing: 0

        Text {
          id: actionLabel
          width: parent.width
          text: actionCard.label
          color: actionCard.foreground
          elide: Text.ElideRight
          font.family: actionCard.controller.marketFont
          font.pixelSize: Commons.Style.font.bodySmall * root.uiScale
          font.weight: Font.DemiBold
        }

        Text {
          id: actionDetail
          width: parent.width
          text: actionCard.detail
          wrapMode: root.side ? Text.WordWrap : Text.NoWrap
          color: actionCard.foreground
          opacity: root.controller.labelOpacity(.42)
          elide: Text.ElideRight
          font.family: actionCard.controller.marketFont
          font.pixelSize: Commons.Style.font.caption * root.uiScale
        }
      }
    }

    MouseArea {
      id: actionPointer
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: actionCard.clicked()
    }

    Keys.onReturnPressed: actionCard.clicked()
    Keys.onEnterPressed: actionCard.clicked()
    Keys.onSpacePressed: actionCard.clicked()
  }

}
