pragma ComponentBehavior: Bound
import QtQuick
MouseArea {
  id: target
  required property var bar
  required property bool split
  readonly property bool cutting: containsMouse && enabled && hoverEnabled && visible && bar?.layoutController.v2Mode !== true
  readonly property int cutSign: split ? 0xF0339 : 0xF0190
  property Item dashes
  onCuttingChanged: {
    if (cutting) {
      dashes = line.createObject(target)
      bar.showTooltip(target, 'cut')
    } else if (dashes) {
      bar?.hideTooltip(target)
      dashes.destroy()
    }
  }
  Component.onDestruction: if (dashes) bar?.hideTooltip(target)
  Component {
    id: line
    Column {
      anchors.centerIn: parent; spacing: 3
      visible: target.bar?.tooltipShown === true && target.bar.tooltipTarget === target
      Repeater {
        model: 5
        Rectangle { width: 1; height: 2.5; color: target.bar?.signPalette?.ink ?? target.bar?.visualTokens.stateService?.selectedColor ?? target.bar?.urgent }
      }
    }
  }
}
