pragma ComponentBehavior: Bound
import QtQuick

// Keep each provider's button and wheel owner. Only the leading cell paints
// the shared row; hiding a device automatically hands it to the next cell.
LightCell {
  id: meter
  required property var sign
  property bool muted: false
  property bool warning: false
  property bool charging: false
  m: null
  onSignChanged: if (sign) m = sign.m
  implicitWidth: sign?.hitWidth ?? 0
  implicitHeight: sign?.lightRow.height ?? 0
  opacity: 1
  travel: sign?.inBow ? 0 : 50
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
  readonly property Component ghost: sign?.inBow ? bow : lines.sourceComponent
  readonly property Component bow: Component {
    Item {
      rotation: arc.single ? (meter.peers.indexOf(meter.sign) - (meter.peers.length - 1) / 2) * .6 * 180 / Math.PI : 0
      LightCell {
        id: arc
        readonly property bool single: !!parent.parent?.single
        anchors.fill: parent
        m: meter.m
        readonly property var bar: meter.sign?.widget?.bar
        readonly property var target: pointer.containsMouse ? at(pointer.mouseX, pointer.mouseY) : null
        function at(x, y) {
          return meter.peers[m.sector(x - width/2, height/2 + 8 - y, meter.peers.length)]?.widget ?? null
        }
        open: meter.peers.some(s => s.widget?.opened)
        property Item offered
        onTargetChanged: {
          if (target) bar?.showTooltip(target, target.lightTag()[1])
          else if (offered) bar?.hideTooltip(offered)
          offered = target
        }
        // Share the stroke shader: a changed reading updates just its piece,
        // never rasterizes or uploads a new texture for the whole arc.
        LightStroke {
          cell: arc; dy: 8; pen: 4.6; heat: 0; visible: !arc.single
          warning: meter.peers.some(s => s.meter?.critical)
        }
        Repeater {
          model: arc.single ? [meter.sign] : meter.peers
          delegate: Item {
            id: sector
            required property int index
            required property var modelData
            readonly property bool alarm: !!modelData.meter?.critical
            readonly property bool selected: arc.single || modelData.widget === arc.target || !!modelData.widget?.opened
            opacity: !arc.single && arc.m.lifted === modelData ? arc.m.palette.fade : 1
            anchors.centerIn: parent; anchors.verticalCenterOffset: arc.single ? 13 : 8
            rotation: arc.single ? 0 : (index - (meter.peers.length - 1) / 2) * .6 * 180 / Math.PI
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
          onActivated: event => {
            arc.bar?.hideTooltip(null)
            arc.at(event.x, event.y)?.toggle()
          }
          onWheel: event => meter.sign?.scrollBy(event.angleDelta.y)
        }
      }
    }
  }
  Loader {
    id: lines
    active: !!meter.sign && !meter.sign.inBow && meter.peers[0] === meter.sign
    x: (meter.m.palette.bw - width)/2; y: (meter.height - height)/2
    sourceComponent: LightIcon {
      readonly property bool single: !!parent?.single
      cell: meter; kind: 'lines'; hot: false
      x: 0; y: 0; height: 184
      opacity: 1
      pieces: (single ? [meter.sign] : meter.peers).map(s => {
        const line = s.meter
        return [s.modelData, line?.painted ?? 0, line?.muted, line?.warning, line?.charging,
          line?.hovered || line?.open, !single && meter.m.lifted === s ? meter.m.palette.fade : meter.m.low]
      })
    }
  }
}
