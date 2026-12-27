pragma ComponentBehavior: Bound

import QtQuick

Item {
  id: root

  required property var bar
  property string region: ""
  property string screenName: ""
  property var entries: []
  readonly property Item contentItem: content.item

  visible: entries.length > 0
  implicitWidth: contentItem ? contentItem.implicitWidth : 0
  implicitHeight: contentItem ? contentItem.implicitHeight : 0
  width: implicitWidth
  height: implicitHeight

  Loader {
    id: content
    sourceComponent: horizontalList
  }

  Component {
    id: horizontalList

    Row {
      Repeater {
        model: root.entries
        Loader {
          id: extra
          required property var modelData
          readonly property string provider: root.bar.visualTokens?.family === 'v1'
            && root.bar.v1PluginSpecs().some(s => s.native && s.pluginId === root.bar.entryId(modelData))
            ? root.bar.entryId(modelData) : ''
          sourceComponent: provider ? pill : plain
          Component {
            id: pill
            GroupSlot { bar: root.bar; groupId: 'G:' + extra.provider; screenName: root.screenName }
          }
          Component {
            id: plain
            WidgetSlot { bar: root.bar; entry: extra.modelData; region: root.region; screenName: root.screenName }
          }
        }
      }
    }
  }
}
