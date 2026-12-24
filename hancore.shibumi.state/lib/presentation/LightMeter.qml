import QtQuick
import qs.Commons as Commons

LightCell {
  id: meter
  required property var sign
  property bool control: false
  property bool muted: false
  property bool warning: false
  // A style switch can release the owning slot before the last binding pass.
  property real pen: control ? m.controlPen : m.stroke
  m: null
  onSignChanged: if (sign) m = sign.m
  implicitWidth: sign?.hitWidth ?? 0
  implicitHeight: sign?.lightRow.height ?? 0
  travel: sign?.lightRow.span ?? 0
  LightStroke {
    cell: meter
    dx: meter.sign?.inkOffset ?? 0
    dy: meter.sign?.lightRow.dy ?? 0
    pen: meter.pen
    line: Qt.vector4d(0, meter.travel / 2, 0, -meter.travel / 2)
    track: true
    warning: meter.warning
    heat: warning ? 0 : meter.heat
    progress: meter.painted
    lit: meter.control ? Math.min(1, progress * 30) * (meter.muted ? 0.25 : 1) : 1
    Behavior on progress { enabled: meter.control && !Commons.Style.reduceMotion; NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
  }
}
