pragma ComponentBehavior: Bound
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
  // Compare to the last displayed step. Don't dirty any shader uniforms
  // for jitter around a rounding boundary. Alarms always bypass the filter.
  readonly property bool critical: fraction >= .9
  property int brightness: -1
  onFractionChanged: {
    const q = 16 * Math.pow(Math.max(0, Math.min(1, fraction * 1.25)), .8)
    if (Math.abs(q - brightness) >= 1) brightness = Math.round(q)
  }
  Binding { target: meter.sign; property: 'meter'; value: meter; when: !!meter.sign }
  readonly property var peers: sign?.place?.peers ?? []
  // The host mounts the leader's arc over the full row. Keep routing and
  // painting on the same ordered peer list, including during layout edits.
  readonly property Component bow: Component {
    Item {
      LightCell {
        id: arc
        anchors.fill: parent
        m: meter.m
        readonly property var bar: meter.sign?.widget?.bar
        readonly property var target: pointer.containsMouse ? at(pointer.mouseX, pointer.mouseY) : null
        function at(x, y) {
          return meter.peers[m.sector(x - width/2, height/2 + 8 - y, meter.peers.length)]?.widget ?? null
        }
        open: meter.peers.some(s => s.widget?.opened)
        onTargetChanged: if (target) bar?.showTooltip(target, target.lightTag()[1])
        // Share the stroke shader: a changed reading updates just its piece,
        // never rasterizes or uploads a new texture for the whole arc.
        LightStroke {
          cell: arc; dy: 8; pen: 4.6; heat: 0
          warning: meter.peers.some(s => s.meter?.critical)
        }
        Repeater {
          model: meter.peers
          delegate: Item {
            id: sector
            required property int index
            required property var modelData
            readonly property bool alarm: !!modelData.meter?.critical
            readonly property bool selected: modelData.widget === arc.target || !!modelData.widget?.opened
            anchors.centerIn: parent; anchors.verticalCenterOffset: 8
            rotation: (index - (meter.peers.length - 1) / 2) * .6 * 180 / Math.PI
            LightStroke {
              cell: arc; opacity: 1; radius: 18; sweep: .155 / Math.PI; rotation: -sweep * 180
              warning: sector.alarm; heat: sector.selected && !warning ? 1 : 0
              readonly property real q: warning || sector.selected ? 1 : Math.max(0, sector.modelData.meter?.brightness ?? 0) / 16
              core: warning ? palette.warning : palette.mix(Qt.tint(palette.plate, palette.track), palette.core, q)
              body: 'transparent'; glow: Qt.rgba(core.r, core.g, core.b, palette.glow.a * q * .55)
            }
            LightStroke {
              cell: arc; opacity: 1; pen: 1.6; line: Qt.vector4d(0,-7,0,-11)
              warning: sector.alarm; heat: sector.selected && !warning ? 1 : 0
              core: warning ? palette.warning : palette.dim; body: 'transparent'; glow: 'transparent'
            }
          }
        }
        BarMouseArea {
          id: pointer
          bar: arc.bar; anchors.fill: parent
          hoverEnabled: true; cursorShape: Qt.PointingHandCursor
          onExited: arc.bar?.hideTooltip(null)
          onActivated: event => {
            arc.bar?.hideTooltip(null)
            arc.at(event.x, event.y)?.toggle()
          }
          onWheel: event => meter.sign?.scrollBy(event.angleDelta.y)
        }
      }
    }
  }
  LightStroke {
    visible: !meter.sign?.inBow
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
