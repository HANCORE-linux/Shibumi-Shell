import QtQuick

Item {
  required property var bar
  property var screen: null
  property bool validScreen: true
  function retireSurface() { visible = false }
}
