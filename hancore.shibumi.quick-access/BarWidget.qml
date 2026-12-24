pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons as Commons
import "../hancore.shibumi.state/lib/presentation" as Presentation

Item {
  id: root

  property var bar: null
  property string moduleName: "hancore.shibumi.quick-access"
  property var settings: ({})
  property var quickAccessServiceOverride: null
  property var targetScreenOverride: null
  Presentation.HostTokens { id: hostTokens; bar: root.bar }
  readonly property var tokens: bar && "visualTokens" in bar
    && bar.visualTokens ? bar.visualTokens : hostTokens
  readonly property color widgetInk: tokens
    && typeof tokens.widgetContentColor === "function"
    ? tokens.widgetContentColor(settings,
      bar ? bar.urgent : Commons.Color.accent)
    : (bar ? bar.urgent : Commons.Color.accent)
  readonly property bool iconOnly: tokens && tokens.v2Shell !== true
    && settings && settings.displayMode === "icon-only"
  readonly property var light: tokens.lightFor?.(root) ?? null
  readonly property string displayMode: light || iconOnly ? "full" : String(settings
    && settings.displayMode !== undefined ? settings.displayMode
    : (settings && settings.compact === true ? "icon" : "full"))
  readonly property bool compact: displayMode === "icon"
  readonly property bool textMode: displayMode === "text"
  readonly property var picker: quickAccessServiceOverride
    || (bar && bar.shell && typeof bar.shell.serviceFor === "function"
      ? bar.shell.serviceFor("hancore.shibumi.quick-access") : null)
  readonly property var targetWindow: root.QsWindow && root.QsWindow.window
    ? root.QsWindow.window : null
  readonly property var targetScreen: targetScreenOverride
    || (targetWindow ? targetWindow.screen : null)
  readonly property bool opened: picker && picker.opened
    && picker.activeScreenName === (targetScreen ? String(targetScreen.name || "") : "")
  readonly property bool panelLoaded: opened
  readonly property bool idleInhibited: picker
    ? picker.idleInhibited === true : false

  visible: bar !== null && tokens !== null && picker !== null
  readonly property real actionGap: tokens && tokens.inkSpacing && !textMode ? tokens.iconGap : 0
  readonly property real normalSignHeight: light ? light.longQuickGap - light.longMediaBelow + light.quickBelow : 0
  implicitWidth: light ? light.palette.bw : visible ? actionRow.implicitWidth - actionGap + 2 * tokens.pillPaddingX : 0
  implicitHeight: light?.paper ? 2 * light.quickBelow : light ? light.quickGap - light.mediaBelow + light.quickBelow : visible && bar ? bar.barSize : 0

  function showTip(owner, text) {
    if (bar) bar.showTooltip(owner, text)
  }

  function hideTip(owner) {
    if (bar) bar.hideTooltip(owner)
  }

  function openMode(mode) {
    if (!picker) return false
    if (bar) bar.requestPopout(root)
    return picker.openMode(mode, targetScreen)
  }

  function toggleMode(mode) {
    if (!picker) return false
    if (picker.opened && picker.mode === mode) {
      picker.close()
      return true
    }
    return openMode(mode)
  }

  function open() { return openMode("wallpaper") }
  function close() { if (picker) picker.close() }
  function toggle() { return toggleMode("wallpaper") }
  function toggleIdleInhibitor() {
    return picker && typeof picker.toggleIdleInhibitor === "function"
      ? picker.toggleIdleInhibitor() : false
  }
  function closeForPopoutSwitch() { close() }

  function childPanelWidget(pluginId) {
    const id = String(pluginId || "")
    return id === "hancore.shibumi.picker" || id === "hancore.shibumi.media-browser"
      ? root : null
  }

  onOpenedChanged: {
    if (!opened && bar && typeof bar.releasePopout === "function")
      bar.releasePopout(root)
  }
  Component.onDestruction: {
    if (opened) close()
    if (bar && typeof bar.releasePopout === "function")
      bar.releasePopout(root)
  }

  IdleInhibitor {
    window: root.targetWindow
    enabled: root.targetWindow !== null && root.idleInhibited
  }

  Presentation.PillSurface {
    visible: !root.light
    tokenSource: root.tokens
    settings: root.settings
    v1AppearanceEnabled: true
    anchors.fill: parent
    anchors.topMargin: root.bar && !root.bar.vertical
      ? Math.round((parent.height - root.tokens.pillHeight) / 2) : 0
    anchors.bottomMargin: anchors.topMargin
    bar: root.bar
  }

  Row {
    id: actionRow
    anchors.centerIn: parent
    spacing: root.light || root.actionGap ? 0 : Commons.Style.space(4)

    ActionIcon {
      visible: root.displayMode === "full"
      icon: root.idleInhibited
        ? String.fromCodePoint(0xF06E8) : String.fromCodePoint(0xF06E9)
      position: -1
      nerdGlyph: true
      inactiveOpacity: 0.45
      active: root.idleInhibited
      tooltip: active ? "Idle inhibited: ON" : "Idle inhibited: OFF"
      onTriggered: root.toggleIdleInhibitor()
    }

    ActionIcon {
      visible: root.displayMode === "full"
      icon: "collections"
      active: root.picker && root.picker.opened && root.picker.mediaMode
      tooltip: "Left: Screenshots  Right: Videos"
      onTriggered: function(button) {
        root.toggleMode(button === Qt.RightButton ? "videos" : "screenshots")
      }
    }

    ActionIcon {
      visible: root.displayMode !== "text"
      position: 1
      icon: "palette"
      active: root.picker && root.picker.opened && root.picker.imageMode
      tooltip: "Left: Themes  Right: Wallpapers"
      onTriggered: function(button) {
        root.toggleMode(button === Qt.RightButton ? "wallpaper" : "theme")
      }
    }

    TextAction {
      visible: root.textMode
      label: "IDLE"
      active: root.idleInhibited
      tooltip: active ? "Idle inhibited: ON" : "Idle inhibited: OFF"
      onTriggered: root.toggleIdleInhibitor()
    }

    TextAction {
      visible: root.textMode
      label: "MEDIA"
      active: root.picker && root.picker.opened && root.picker.mediaMode
      tooltip: "Left: Screenshots  Right: Videos"
      onTriggered: function(button) {
        root.toggleMode(button === Qt.RightButton ? "videos" : "screenshots")
      }
    }

    TextAction {
      visible: root.textMode
      label: "THEME"
      active: root.picker && root.picker.opened && root.picker.imageMode
      tooltip: "Left: Themes  Right: Wallpapers"
      onTriggered: function(button) {
        root.toggleMode(button === Qt.RightButton ? "wallpaper" : "theme")
      }
    }
  }

  component ActionIcon: Item {
    id: action
    function lightY() { return height - root.light.quickBelow }
    function lightTag() {
      return nerdGlyph ? [icon.codePointAt(0), ...tooltip.split(': ')] : [0xF01D8, ...tooltip.split('  ')]
    }
    required property string icon
    required property bool active
    required property string tooltip
    property bool nerdGlyph: false
    property int position: 0
    property real inactiveOpacity: 0.62
    readonly property color iconColor: active ? root.widgetInk
      : Qt.rgba(root.widgetInk.r, root.widgetInk.g,
          root.widgetInk.b, inactiveOpacity)
    signal triggered(int button)

    anchors.alignWhenCentered: !root.actionGap
    implicitWidth: root.light ? root.width / 3 : root.actionGap ? Math.max(21, root.actionGap
      + (nerdGlyph ? nerdIcon : symbolIcon).inkWidth) : Commons.Style.space(22)
    implicitHeight: root.light ? root.height : root.tokens ? root.tokens.slotHeight : Commons.Style.space(28)
    Loader {
      active: !!root.light
      anchors.fill: parent
      z: 1
      sourceComponent: Presentation.LightCell {
        id: dot
        m: root.light
        open: action.position !== -1 && root.opened && action.active
        Loader {
          active: dot.m.paper
          x: action.position * (11 - action.width); width: parent.width; height: parent.height
          sourceComponent: Presentation.LightText {
            printed: true
            text: symbol(action.icon); pixels: 11; limit: 11; centerY: action.height / 2
            font.family: root.bar.fontFamily; font.weight: Font.Normal
            color: dot.open || dot.hovered ? root.tokens.accent : action.nerdGlyph && !action.active ? root.tokens.track : root.tokens.ink
          }
        }
        Presentation.LightStroke {
          cell: dot; rail: palette.dim; pen: m.small
          dx: action.position * (m.spacing - action.width)
          dy: action.height / 2 - m.quickBelow
          lit: (action.position === -1 ? action.active : dot.open) ? 1 : heat
        }
      }
    }

    Presentation.BarGlyph {
      id: symbolIcon
      anchors.centerIn: parent
      anchors.alignWhenCentered: !root.actionGap
      visible: !root.light && !action.nerdGlyph
      text: action.icon
      optical: !root.bar || !root.bar.vertical
      color: action.iconColor
      font.pixelSize: 14
      font.weight: Font.Medium
      fill: action.active ? 1 : 0
      Behavior on color { ColorAnimation { duration: 150 } }
    }

    Presentation.BarGlyph {
      id: nerdIcon
      anchors.centerIn: parent
      anchors.alignWhenCentered: !root.actionGap
      visible: !root.light && action.nerdGlyph
      optical: !root.bar || !root.bar.vertical
      text: action.icon
      color: action.iconColor
      font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
      font.pixelSize: Commons.Style.space(14)
      Behavior on color { ColorAnimation { duration: 150 } }
    }

    Presentation.BarMouseArea {
      bar: root.bar
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onEntered: root.showTip(action, action.tooltip)
      onExited: root.hideTip(action)
      onActivated: function(mouse) {
        root.hideTip(action)
        action.triggered(mouse.button)
      }
    }
  }

  component TextAction: Item {
    id: textAction

    required property string label
    required property bool active
    required property string tooltip
    signal triggered(int button)

    implicitWidth: actionLabel.implicitWidth + Commons.Style.space(4)
    implicitHeight: root.tokens
      ? root.tokens.slotHeight : Commons.Style.space(28)

    Presentation.IconText {
      id: actionLabel
      barText: true
      anchors.centerIn: parent
      text: textAction.label
      color: textAction.active ? root.widgetInk
        : Qt.rgba(root.widgetInk.r, root.widgetInk.g,
            root.widgetInk.b, 0.62)
      font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
      font.pixelSize: Commons.Style.font.caption
      font.weight: textAction.active ? Font.DemiBold : Font.Medium
      renderType: Text.NativeRendering
    }

    Presentation.BarMouseArea {
      bar: root.bar
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onEntered: root.showTip(textAction, textAction.tooltip)
      onExited: root.hideTip(textAction)
      onActivated: function(mouse) {
        root.hideTip(textAction)
        textAction.triggered(mouse.button)
      }
    }
  }
}
