import QtQuick
import qs.Commons as Commons

Item {
  id: head
  required property var panel
  property alias leading: mark.sourceComponent
  property alias icon: glyph.text
  property alias iconFamily: glyph.font.family
  property alias title: heading.text
  property alias status: detail.text
  property alias statusElide: detail.elide
  property bool singleLine: false
  property bool wrapTitle: false
  property string value: ""
  default property alias actions: trailing.data
  // Rows span the same content width: leading slot, text column, trailing edge.
  readonly property int gutter: Commons.Style.space(6)
  readonly property int slot: Commons.Style.space(20)
  readonly property int textX: slot + Commons.Style.space(6)
  // Native caption and body faces differ by a raster pixel at the edges.
  readonly property real bearing: 1 / (Window.window?.devicePixelRatio ?? 1)
  width: parent.width
  implicitHeight: Math.max(actionsRow.height, heading.height + detail.height)

  Loader {
    id: mark
    anchors.verticalCenter: parent.verticalCenter
    width: head.slot; height: width
  }
  PanelGlyph {
    id: glyph
    visible: !mark.sourceComponent
    width: head.slot; height: parent.height
    font.pixelSize: Commons.Style.font.heading
    color: head.panel.controlAccent
  }
  Column {
    x: head.textX
    width: Math.max(0, actionsRow.x - x - Commons.Style.space(4))
    anchors.verticalCenter: parent.verticalCenter
    PanelHeading {
      id: heading
      width: parent.width
      height: head.wrapTitle ? Math.max(Commons.Style.space(18), implicitHeight) : Commons.Style.space(18)
      wrapMode: head.wrapTitle ? Text.Wrap : Text.NoWrap
      maximumLineCount: head.wrapTitle ? 2 : 1
      font.family: head.panel.bar ? head.panel.bar.fontFamily : Commons.Style.font.family
      font.capitalization: Font.MixedCase; font.letterSpacing: 0
      color: head.panel.controlForeground
      textFormat: Text.PlainText; elide: Text.ElideRight
    }
    Text {
      id: detail
      leftPadding: head.bearing
      // Column skips invisible rows, but the head reserves the status line.
      visible: !head.singleLine && text !== ""
      width: parent.width; height: head.singleLine ? 0 : Commons.Style.space(14)
      font.family: heading.font.family; font.pixelSize: Commons.Style.font.caption
      color: head.panel.controlMutedHigh
      textFormat: Text.PlainText; maximumLineCount: 1; elide: Text.ElideRight
      verticalAlignment: Text.AlignVCenter
    }
  }
  Row {
    id: actionsRow
    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
    spacing: Commons.Style.space(8)
    Row { id: trailing; anchors.verticalCenter: parent.verticalCenter; spacing: Commons.Style.space(4) }
    Loader {
      active: head.value !== ""
      visible: active
      anchors.verticalCenter: parent.verticalCenter
      sourceComponent: PanelGlyph {
        text: head.value; inkAlignment: Text.AlignRight
        font.family: heading.font.family; font.pixelSize: Commons.Style.font.display
        font.weight: Font.DemiBold; color: head.panel.controlAccent
      }
    }
  }
}
