pragma ComponentBehavior: Bound
import QtQuick
import qs.Commons as Commons

Column {
  id: root
  required property var page
  readonly property var controller: page.controller
  readonly property var service: controller.stateService
  readonly property var arcs: controller.requestedStateConfig.v3Arcs ?? ({})
  readonly property var units: Object.keys(service.arcSources)
  readonly property var labels: ({all:'All', menu:'Menu', workspaces:'Workspaces', status:'Status', clock:'Clock', media:'Media',
    quick:'Quick access', ai:'AI', hardware:'Hardware', system:'System', active:'Active workspace', none:'No reading',
    both:'Updates + bell', updates:'Updates', bell:'Bell', minutes:'Minutes', day:'Day', track:'Track', volume:'Volume',
    session:'Session limit', week:'Weekly limit', cpu:'CPU', memory:'Memory', gpu:'GPU', temperature:'Temperature',
    storage:'Storage', battery:'Battery', brightness:'Brightness', off:'Off', change:'On change', dim:'Dimmed', bright:'Bright'})
  readonly property real size: Math.min(Commons.Style.font.bodySmall * page.uiScale, width / 42)
  readonly property real gap: Commons.Style.space(4)
  property string expanded: ''
  spacing: gap
  function mode(unit) { return arcs[unit]?.light ?? 'dim' }
  component Caption: Text {
    color: root.page.foreground; font.family: root.controller.marketFont
    font.pixelSize: root.size; verticalAlignment: Text.AlignVCenter
  }
  component Choice: CompactSettingChoice {
    controller: root.controller; foreground: root.page.foreground; accent: root.page.accent
    fontSize: root.size; horizontalPadding: 1
    border.width: activeFocus ? 2 : 1
    border.color: activeFocus ? foreground : selected ? accent : controller.controlBorderColor
  }
  Caption {
    text: 'LIGHT FRAMES'; opacity: .54; font.letterSpacing: 1; font.weight: Font.DemiBold
    font.pixelSize: Commons.Style.font.caption * root.page.uiScale
  }
  Caption {
    text: '"On change" lights the frame for a second when its reading changes.'
    width: parent.width; wrapMode: Text.WordWrap; opacity: .76; bottomPadding: root.gap
  }
  Repeater {
    model: ['all', ...root.units]
    delegate: Item {
      id: row
      required property string modelData
      readonly property string unit: modelData
      readonly property bool plain: unit === 'workspaces' || unit === 'quick' || unit === 'menu'
      readonly property var sources: plain ? root.service.arcSources[unit] : unit === 'all' ? []
        : root.controller.lightHost?.anchor?.frames?.sources(unit) ?? []
      readonly property string current: sources.includes(root.arcs[unit]?.source) ? root.arcs[unit].source : sources[0] ?? ''
      readonly property real line: Commons.Style.space(25)
      width: root.width; height: Math.max(line, selector.implicitHeight)
      onHeightChanged: if (height > line) Qt.callLater(() => root.page.revealRequested(row))
      Caption { text: root.labels[row.unit]; height: row.line }
      Caption {
        visible: row.unit !== 'all' && row.sources.length <= 1
        x: selector.x; height: row.line; text: root.labels[row.current] ?? 'No reading'
      }
      Column {
        id: selector
        x: row.width * .20; width: row.width * .27; spacing: root.gap
        Choice {
          id: trigger
          width: parent.width; visible: row.sources.length > 1
          label: (root.labels[row.current] ?? '') + (root.expanded === row.unit ? ' ▴' : ' ▾')
          Accessible.name: root.labels[row.unit] + ' reading ' + label
          onClicked: root.expanded = root.expanded === row.unit ? '' : row.unit
        }
        Repeater {
          model: trigger.visible && root.expanded === row.unit ? row.sources.length : 0
          Choice {
            required property int index
            readonly property string key: row.sources[index] ?? ''
            width: parent.width; label: root.labels[key] ?? ''; selected: key === row.current
            onClicked: {
              root.service.setArc(row.unit, 'source', key)
              trigger.forceActiveFocus(); root.expanded = ''
            }
          }
        }
      }
      Repeater {
        model: ['off','change','dim','bright']
        Choice {
          required property string modelData
          required property int index
          function offered(unit) { return root.service.frameMode(unit, modelData) === modelData }
          visible: offered(row.unit)
          readonly property real slot: (row.width * .51 - 3 * root.gap) / 4
          readonly property real extra: Math.max(0, root.size * 6.4 - slot)
          width: slot + (index === 0 ? -extra : index === 1 ? extra : 0)
          x: row.width * .49 + index * (slot + root.gap) - (index === 1 ? extra : 0)
          label: root.labels[modelData]
          Accessible.name: root.labels[row.unit] + ' ' + label
          selected: row.unit === 'all' ? root.units.every(id => root.mode(id) === (offered(id) ? modelData : 'dim')) : root.mode(row.unit) === modelData
          onClicked: { root.expanded = ''; root.service.setArc(row.unit, 'light', modelData) }
        }
      }
    }
  }
}
