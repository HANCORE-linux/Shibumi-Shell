import Quickshell
import Quickshell.Wayland
import QtQuick

// Transient output-local surface. Only the plate moves, never the window.
PanelWindow {
  id: root
  required property var bar
  required property Item surface
  readonly property var panel: surface?.panel
  visible: !!surface?.showing
  Component.onCompleted: surface.parent = contentItem
  color: 'transparent'
  anchors { top: true; bottom: true; left: true; right: true }
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: 'shibumi-light'
  WlrLayershell.keyboardFocus: panel ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
  mask: Region {
    x: root.bar.position === 'right' ? 0 : root.bar.barSize
    width: root.panel ? root.width - root.bar.barSize : 0
    height: root.height
  }
  MouseArea {
    anchors.fill: parent
    onClicked: root.panel?.close()
  }
}
