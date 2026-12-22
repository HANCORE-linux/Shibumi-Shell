pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons as Commons

Column {
  id: stat
  required property var panel
  required property string label
  required property string value
  width: (parent.width - parent.columnSpacing) / 2

  Text {
    id: reading
    width: parent.width; height: Commons.Style.space(17)
    text: stat.value; color: stat.panel.controlForeground
    font.family: stat.panel.bar ? stat.panel.bar.fontFamily : Commons.Style.font.family
    font.pixelSize: Commons.Style.font.body
    minimumPixelSize: Commons.Style.font.caption; fontSizeMode: Text.HorizontalFit
    verticalAlignment: Text.AlignVCenter; renderType: Text.NativeRendering
    textFormat: Text.PlainText; elide: Text.ElideRight
  }
  Text {
    width: parent.width; height: Commons.Style.space(14)
    text: stat.label.toUpperCase(); color: stat.panel.controlMutedHigh
    font.family: reading.font.family; font.pixelSize: Commons.Style.font.caption
    verticalAlignment: Text.AlignVCenter; renderType: Text.NativeRendering
    textFormat: Text.PlainText; elide: Text.ElideRight
  }
}
