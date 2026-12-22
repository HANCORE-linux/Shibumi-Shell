import QtQuick

MouseArea {
  id: root

  property var bar: null
  property var registeredBar: null

  signal activated(var mouse)

  function clickDepth() {
    let depth = 0
    for (let item = parent; item; item = item.parent) {
      if (!item.enabled || !item.visible || item.opacity === 0) return -1
      depth++
    }
    return depth
  }

  function triggerPress(button) {
    if (clickDepth() >= 0 && enabled && visible && (acceptedButtons & button))
      activated({ button: button, x: width / 2, y: height / 2 })
  }

  onBarChanged: {
    if (registeredBar && registeredBar.unregisterClickTarget)
      registeredBar.unregisterClickTarget(root)
    registeredBar = bar
    if (registeredBar && registeredBar.registerClickTarget)
      registeredBar.registerClickTarget(root)
  }
  onClicked: mouse => activated(mouse)

  Component.onDestruction: {
    if (registeredBar && registeredBar.unregisterClickTarget)
      registeredBar.unregisterClickTarget(root)
  }
}
