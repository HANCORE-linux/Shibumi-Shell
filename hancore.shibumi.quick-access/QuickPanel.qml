pragma ComponentBehavior: Bound
import QtQuick
import "../hancore.shibumi.state/lib/presentation" as Presentation

// Borrow the invoking output's side overlay, including its focus prime, mask
// and paper binding. The widget Loader still owns this item after reparenting.
Item {
  id: panel
  required property var owner
  readonly property var host: owner.targetWindow?.lightSurface
  readonly property var m: owner.light
  readonly property var p: owner.tokens
  readonly property Item anchorItem: owner
  readonly property Item focusTarget: panel
  property bool focusPrimed: false
  readonly property int contentWidth: Math.min(390, host.screenWidth - 80)
  readonly property int contentHeight: 142
  readonly property point cardOrigin: Qt.point(host.onRight ? host.screenWidth - p.cardInset - contentWidth : p.cardInset,
    Math.max(10, Math.min(host.screen.height - 10 - contentHeight, host.center(owner) - contentHeight/2)))
  x: cardOrigin.x; y: cardOrigin.y; width: contentWidth; height: contentHeight
  Component.onCompleted: {
    host.present(panel, panel)
    forceActiveFocus()
  }
  Component.onDestruction: host?.retire(panel)
  function close() { owner.close() }
  readonly property var actions: [ ['Keep awake','cup'], ['Screenshots','shot','screenshots'],
    ['Videos','film','videos'], ['Themes','brush','theme'], ['Wallpapers','pic','wallpaper'] ]
  property int current: -1
  function activate(i) {
    if (i <= 0) owner.toggleIdleInhibitor()
    else owner.openMode(actions[i][2])
  }
  Keys.onPressed: event => {
    const k = event.key, n = actions.length
    if (k === Qt.Key_Escape) close()
    else if (k === Qt.Key_Tab || k === Qt.Key_Backtab) owner.bar.switchPanelFrom(owner, k === Qt.Key_Backtab || (event.modifiers & Qt.ShiftModifier) ? -1 : 1)
    else if (k === Qt.Key_Left || k === Qt.Key_Up) current = current <= 0 ? n - 1 : current - 1
    else if (k === Qt.Key_Right || k === Qt.Key_Down) current = (current + 1) % n
    else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) {
      if (!event.isAutoRepeat) activate(current)
    } else return
    event.accepted = true
  }
  MouseArea { anchors.fill: parent }
  component Caption: Text {
    textFormat: Text.PlainText
    color: panel.p.dim
    font.family: panel.owner.bar.fontFamily
    font.pixelSize: 10
    font.weight: Font.Medium
    horizontalAlignment: Text.AlignHCenter
  }
  Caption { x: 16; y: 13; text: 'QUICK'; font.letterSpacing: 1.4; font.weight: Font.DemiBold }
  Repeater {
    model: panel.actions
    delegate: MouseArea {
      id: key
      required property int index
      required property var modelData
      readonly property bool on: !index && panel.owner.idleInhibited
      readonly property bool selected: index === panel.current
      width: (panel.width - 16) / panel.actions.length; height: 100
      x: 8 + index * width; y: 31
      hoverEnabled: true; cursorShape: Qt.PointingHandCursor
      onEntered: panel.current = index
      onClicked: panel.activate(index)
      Rectangle {
        width: 46; height: 46; radius: 23
        anchors.horizontalCenter: parent.horizontalCenter; y: 9
        color: key.on ? panel.p.core : panel.p.paperLift ? panel.p.fillActive : Qt.tint(panel.p.plate, panel.p.track)
        border.width: key.selected ? 2 : 0; border.color: panel.p.accent
        Presentation.LightIcon {
          cell: panel; kind: key.modelData[1]; pen: 2; zoom: 1.12
          hot: key.selected && !key.on; inverse: key.on; opacity: 1; visible: true
        }
      }
      Caption {
        width: key.width; y: 66; text: key.modelData[0]
        color: key.selected || key.on ? panel.p.ink : panel.p.dim
        fontSizeMode: Text.HorizontalFit; minimumPixelSize: 7
      }
      Caption { width: key.width; y: 83; visible: key.on; color: panel.p.accent; text: 'on'; font.pixelSize: 9 }
    }
  }
}
