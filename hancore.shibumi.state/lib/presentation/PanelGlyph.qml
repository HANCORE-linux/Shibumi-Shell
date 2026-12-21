import QtQuick
import qs.Commons as Commons

IconText {
  id: glyph
  barText: true
  wholeInk: true
  inkAxisItem: glyph
  inkAlignment: Text.AlignLeft
  horizontalAlignment: inkAlignment ? Text.AlignLeft : Text.AlignHCenter
  font.pixelSize: Commons.Style.font.body
}
