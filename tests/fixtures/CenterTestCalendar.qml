import QtQuick

Item {
  required property var anchorItem
  required property var bar
  required property var ownerWidget
  required property var clockService
  readonly property bool ready: ownerWidget.showDate ? anchorItem.text === ownerWidget.dateText
    : anchorItem.moduleName === "omarchy.clock"
}
