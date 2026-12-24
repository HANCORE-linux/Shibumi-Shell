pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons as Commons

Column {
  id: root

  required property var controller
  property real uiScale: 1
  property color foreground: Commons.Color.menu.text
  property color accent: Commons.Color.menu.selectedText
  property bool motionActive: false
  readonly property bool side: controller.activeFamily === "v3"
  readonly property bool paper: side && controller.sideName === "Paper"
  readonly property var workspaceStyleOptions: paper ? [
    { value: "numbers", label: "Numbers" },
    { value: "kanji", label: "Kanji" }
  ] : side ? [] : [
    { value: "default", label: "Default" },
    { value: "numbers", label: "Numbers" },
    { value: "magic", label: "Magic" },
    { value: "kanji", label: "Kanji" },
    { value: "rings", label: "Frame" },
    { value: "aurora", label: "Aurora" },
    { value: "pacman", label: "Pacman" }
  ]
  readonly property bool ready: workspaceModeRepeater.count === 3
    && workspaceStyleRepeater.count === workspaceStyleOptions.length

  width: parent ? parent.width : 1
  spacing: Commons.Style.space(10)

  PageHeaderHero {
    controller: root.controller
    active: root.motionActive
    pageKey: "workspaces"
    eyebrow: "NAVIGATION"
    title: "Workspaces"
    description: !root.workspaceStyleOptions.length ? "Choose how many workspaces the bar shows."
      : "Choose how many workspaces the bar shows and how their markers look."
    foreground: root.foreground
    accent: root.accent
    uiScale: root.uiScale
  }

  Separator {}
  SectionLabel { text: "VISIBLE WORKSPACES" }

  Row {
    width: parent.width
    spacing: Commons.Style.space(4)

    Repeater {
      id: workspaceModeRepeater
      model: [
        { value: "10", label: "Ten" },
        { value: "5", label: "Five" },
        { value: "active", label: "Active only" }
      ]

      delegate: CompactSettingChoice {
        required property var modelData
        width: (parent.width - parent.spacing * 2) / 3
        controller: root.controller
        label: modelData.label
        selected: String(root.controller.workspaceConfig.mode || "10")
          === modelData.value
        foreground: root.foreground
        accent: root.accent
        uiScale: root.uiScale
        onClicked: root.controller.setWorkspacePreference(
          "mode", modelData.value)
      }
    }
  }

  SectionLabel { visible: markerChoices.visible; text: "MARKER STYLE" }

  Flow {
    id: markerChoices
    visible: root.workspaceStyleOptions.length > 0
    width: parent.width
    spacing: Commons.Style.space(7)

    Repeater {
      id: workspaceStyleRepeater
      model: root.workspaceStyleOptions

      delegate: WorkspaceMarkerPreviewCard {
        required property var modelData
        width: (parent.width - parent.spacing * 3) / 4
        controller: root.controller
        styleKey: root.paper ? "v3Style" : "style"
        styleValue: modelData.value
        label: modelData.label
        foreground: root.foreground
        accent: root.accent
        uiScale: root.uiScale
        onChosen: function(styleValue) {
          root.controller.setWorkspacePreference(styleKey, styleValue)
        }
      }
    }
  }

  component SectionLabel: Text {
    color: root.foreground
    opacity: 0.58
    font.family: root.controller.marketFont
    font.pixelSize: Commons.Style.font.caption * root.uiScale
    font.weight: Font.Medium
    font.letterSpacing: 1
  }

  component Separator: Rectangle {
    width: root.width
    height: 1
    color: root.controller.dividerColor
  }
}
