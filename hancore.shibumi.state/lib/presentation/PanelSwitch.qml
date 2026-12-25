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
  opacity: enabled ? 1 : panel.labelOpacity(.42)
  activeFocusOnTab: true
  cursorRing: activeFocus
  cursorPad: 0
  hasCursor: activeFocus
  Accessible.name: label
  Accessible.role: Accessible.CheckBox
  Accessible.checked: checked
  Accessible.onPressAction: if (enabled && !busy) toggled()
  Keys.onSpacePressed: event => { if (!event.isAutoRepeat && !busy) toggled() }
  Keys.onReturnPressed: event => { if (!event.isAutoRepeat && !busy) toggled() }
  Keys.onEnterPressed: event => { if (!event.isAutoRepeat && !busy) toggled() }

  // A literal selected-color overrides both host colour inputs. Keep the
  // host track and input, but paint the knob independently of that token.
  knobSize: 0
  Rectangle {
    width: Math.max(4, control.trackHeight - 2 * control.knobInset); height: width
    anchors.verticalCenter: parent.verticalCenter
    radius: control.rounded ? width / 2 : 0
    x: (control.width - control.trackWidth) / 2 + (control.checked !== control.mirrored
      ? control.trackWidth - width - control.knobInset : control.knobInset)
    color: control.checked ? control.foreground : Qt.darker(control.foreground, 1.25)
    Behavior on x { NumberAnimation { duration: Commons.Style.duration(120); easing.type: Easing.OutCubic } }
    Behavior on color { ColorAnimation { duration: Commons.Style.duration(120) } }
  }

  Rectangle {
    z: -1
    anchors.centerIn: parent
    width: control.trackWidth; height: control.trackHeight
    radius: control.rounded ? height / 2 : 0
    color: control.checked ? control.panel.controlAccent : "transparent"
    Behavior on color { ColorAnimation { duration: Commons.Style.duration(120) } }
  }
}
