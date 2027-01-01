pragma ComponentBehavior: Bound
import QtQuick

Item {
  id: meter
  required property var sign
  required property real fraction
  required property bool open
  property bool muted: false
  property bool warning: false
  property bool charging: false
  property bool mains: false
  readonly property Item tagIcon: face.item?.mark ?? null
  implicitWidth: sign?.hitWidth ?? 0
  implicitHeight: sign?.lightRow.height ?? 0
  Binding { target: meter.sign; property: 'meter'; value: meter; when: !!meter.sign }
  readonly property var peers: sign?.place?.peers ?? []
  readonly property Component ghost: sign?.grouped ? chip : symbol
  Loader {
    id: face
    // LightCell must observe the surface shared with the tooltip mouse area, not the inner Loader.
    parent: meter.sign?.grouped ? meter.sign : meter.parent?.parent ?? null
    anchors.fill: parent
    z: 1
    active: !!meter.sign && (!meter.sign.grouped || meter.peers[0] === meter.sign)
    sourceComponent: meter.ghost
  }
  readonly property Component symbol: LightCell {
    id: button
    m: meter.sign.m; open: meter.open
    readonly property alias mark: icon
    LightIcon {
      id: icon
      cell: button; kind: meter.sign.modelData
      detail: meter.muted ? 'mute' : meter.charging ? 'charging' : meter.mains ? 'mains' : meter.warning ? 'low' : ''
      level: kind === 'G6' ? (meter.fraction > .5 ? 2 : meter.fraction > .02 ? 1 : 0)
        : kind === 'G13' ? Math.round(meter.fraction * 5) : meter.fraction
    }
  }
  readonly property Component chip: PaperSign {
    id: chip
    m: meter.sign.m
    readonly property var owner: meter.sign.widget
    provider: owner
    glyph: String.fromCodePoint(0xF035B); optical: 1.03
    critical: meter.peers.some(s => s.meter?.fraction >= .9)
    readonly property var bar: owner?.bar
    readonly property var surface: bar?.targetWindow(owner)?.lightSurface
    open: surface?.chooser === chip || meter.peers.some(s => s.widget?.opened)
    function close() {
      if (surface?.chooser !== chip) return
      surface.chooser = null
      bar?.releasePopout(chip)
    }
    Component.onDestruction: close()
    readonly property alias mark: chipIcon
    LightIcon { id: chipIcon; cell: chip; kind: 'chip'; detail: chip.critical ? 'low' : '' }
    BarMouseArea {
      bar: chip.bar; anchors.fill: parent
      hoverEnabled: true; cursorShape: Qt.PointingHandCursor
      onEntered: chip.bar.showTooltip(chip.owner, chip.owner.lightTag()[1])
      onExited: chip.bar?.hideTooltip(chip.owner)
      onActivated: {
        chip.bar.hideTooltip(null)
        if (meter.peers.length === 1) chip.owner.toggle()
        else if (chip.surface.chooser === chip) chip.close()
        else {
          chip.bar.requestPopout(chip, chip.surface.screen.name)
          chip.surface.chooser = chip
        }
      }
      onWheel: event => meter.sign?.scrollBy(event.angleDelta.y)
    }
  }
}
