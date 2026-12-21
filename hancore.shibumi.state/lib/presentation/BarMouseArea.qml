import QtQuick
MouseArea { id: root
  property var bar: null
  property var registeredBar: null
  function clickDepth() {
    let n = 0; for (let item = parent; item; item = item.parent) { if (!item.enabled || !item.visible || item.opacity === 0) return -1; n++ } return n
  }
  signal activated(var mouse)
  function triggerPress(button) {
    if (clickDepth() >= 0 && enabled && visible && (acceptedButtons & button)) activated({button: button, x: width / 2, y: height / 2})
  }
  onBarChanged: {
    if (registeredBar && registeredBar.unregisterClickTarget) registeredBar.unregisterClickTarget(root)
    registeredBar = bar
    if (registeredBar && registeredBar.registerClickTarget) registeredBar.registerClickTarget(root)
  }
  Component.onDestruction: if (registeredBar && registeredBar.unregisterClickTarget) registeredBar.unregisterClickTarget(root)
  onClicked: mouse => activated(mouse)
}
