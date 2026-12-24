pragma ComponentBehavior: Bound

import QtQuick

Rectangle {
  id: root

  required property var bar
  required property var paletteTokens
  property var layoutSession: null
  property string screenName: ""

  color: paletteTokens.plate
}
