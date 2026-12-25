import Quickshell
import Quickshell.Wayland
import QtQuick

// Transient output-local surface. Only the plate moves, never the window.
PanelWindow {
  id: root
  required property var bar
  required property Item surface
  readonly property var panel: surface?.popup ?? surface?.panel
  visible: !!surface?.showing
  Component.onCompleted: surface.parent = contentItem
  color: 'transparent'
  anchors { top: true; bottom: true; left: true; right: true }
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: 'shibumi-light'
  WlrLayershell.keyboardFocus: !panel ? WlrKeyboardFocus.None
    : surface.chooser ? WlrKeyboardFocus.Exclusive
    : panel.focusPrimed === false ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
  // ShibumiPanel's own window never maps here. Prime its focus on this surface instead.
  Timer {
    interval: 75
    running: root.panel?.focusPrimed === false
    onTriggered: if (root.panel) root.panel.focusPrimed = true
  }
  mask: Region {
    x: root.bar.position === 'right' ? 0 : root.bar.barSize
    width: root.panel ? root.width - root.bar.barSize : 0
    height: root.height
  }
  MouseArea {
    anchors.fill: parent
    focus: !!root.surface?.popup
    Keys.onEscapePressed: root.surface?.popup?.close()
    onClicked: root.panel?.close()
  }
}
