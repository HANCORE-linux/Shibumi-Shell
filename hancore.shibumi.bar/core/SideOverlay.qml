import Quickshell
import Quickshell.Wayland
import QtQuick

// Transient output-local surface. Only the plate moves, never the window.
PanelWindow {
  id: root
  required property var bar
  required property Item surface
  visible: !!surface?.showing
  Component.onCompleted: surface.parent = contentItem
  color: 'transparent'
  anchors { top: true; bottom: true; left: true; right: true }
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: 'shibumi-light'
  mask: Region {}
}
