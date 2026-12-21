import QtQuick
import qs.Commons as Commons
import qs.Ui as Ui

Ui.ToggleSwitch {
  id: control
  required property var panel
  required property string label
  trackHeight: Commons.Style.space(16)
  rounded: panel.controlRadius > 0
  foreground: checked ? (panel.bar?.background ?? Commons.Color.background) : panel.controlForeground
  accent: checked ? foreground : panel.controlAccent
  opacity: enabled ? 1 : 0.42
  activeFocusOnTab: true
  cursorRing: activeFocus
  cursorPad: 0
  hasCursor: activeFocus
  Accessible.name: label
  Accessible.role: Accessible.CheckBox
  Accessible.checked: checked
  Accessible.onPressAction: if (enabled && !busy) toggled()
  Keys.onSpacePressed: if (!busy) toggled()
  Keys.onReturnPressed: if (!busy) toggled()
  Keys.onEnterPressed: if (!busy) toggled()

  // The host paints a translucent selected fill. Keep its track, knob,
  // pointer handling and motion; supply only the missing accent underlay.
  Rectangle {
    z: -1
    anchors.centerIn: parent
    width: control.trackWidth; height: control.trackHeight
    radius: control.rounded ? height / 2 : 0
    color: control.checked ? control.panel.controlAccent : "transparent"
    Behavior on color { ColorAnimation { duration: Commons.Style.duration(120) } }
  }
}
