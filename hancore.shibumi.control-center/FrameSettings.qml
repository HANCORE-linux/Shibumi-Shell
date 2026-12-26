pragma ComponentBehavior: Bound
import QtQuick
import qs.Commons as Commons
import "../hancore.shibumi.state/lib/presentation" as Presentation

Column {
  id: root
  required property var page
  readonly property var controller: page.controller
  readonly property var service: controller.stateService
  readonly property var frames: controller.lightHost?.anchor?.frames
  readonly property var arcs: controller.requestedStateConfig.v3Arcs ?? ({})
  readonly property var units: Object.keys(service.arcSources)
  readonly property var labels: ({menu:'Menu', workspaces:'Workspaces', status:'Status', clock:'Clock', media:'Media',
    quick:'Quick', ai:'AI', hardware:'Hardware', system:'System', active:'Active workspace', none:'No reading',
    both:'Updates + bell', updates:'Updates', bell:'Bell', minutes:'Minutes', day:'Day', track:'Track', volume:'Volume',
    session:'Session limit', week:'Weekly limit', cpu:'CPU', memory:'Memory', gpu:'GPU', temperature:'Temperature',
    storage:'Storage', battery:'Battery', brightness:'Brightness', off:'Off', change:'On change', dim:'Dimmed', bright:'Bright'})
  readonly property real size: Math.min(Commons.Style.font.bodySmall * page.uiScale, width / 42)
  readonly property real captionSize: Math.min(Commons.Style.font.caption * page.uiScale, width / 48)
  property string picked: units[0]
  readonly property var sources: readings(picked)
  readonly property string current: reading(picked, sources)
  readonly property string light: mode(picked)
  spacing: Commons.Style.space(4)

  function mode(unit) { return arcs[unit]?.light ?? 'dim' }
  function readings(unit) {
    const list = service.arcSources[unit]
    return list.length === 1 ? list : frames?.sources(unit) ?? []
  }
  function reading(unit, list) {
    const key = arcs[unit]?.source
    return list.includes(key) ? key : list[0] ?? 'none'
  }
  component Caption: Text {
    textFormat: Text.PlainText
    color: root.page.foreground; font.family: root.controller.marketFont
    font.pixelSize: root.size; verticalAlignment: Text.AlignVCenter
  }
  component Choice: Item {
    id: choice
    required property string label
    property bool selected: false
    property bool action: false
    property bool island: false
    signal clicked()
    implicitWidth: caption.implicitWidth
    implicitHeight: Commons.Style.space(23)
    activeFocusOnTab: true
    Accessible.role: action ? Accessible.Button : Accessible.RadioButton
    Accessible.name: island ? label : root.labels[root.picked] + ' ' + label
    Accessible.checkable: !action
    Accessible.checked: selected
    Accessible.onPressAction: clicked()
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
    Keys.onSpacePressed: clicked()
    Keys.onRightPressed: nextItemInFocusChain(true).forceActiveFocus(Qt.TabFocusReason)
    Keys.onLeftPressed: nextItemInFocusChain(false).forceActiveFocus(Qt.BacktabFocusReason)
    Caption {
      id: caption
      anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom
      height: choice.island ? Commons.Style.space(18) : parent.height
      font.pixelSize: choice.island ? root.captionSize : root.size
      text: choice.label
      color: choice.selected ? root.page.accent : root.page.foreground
      opacity: choice.selected || pointer.containsMouse || choice.activeFocus ? 1 : .62
    }
    Rectangle {
      anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom
      visible: choice.selected; color: root.page.accent
      width: choice.island ? Commons.Style.space(26) : parent.width; height: Commons.Style.space(2)
    }
    Rectangle {
      anchors.fill: parent; visible: choice.activeFocus
      color: 'transparent'; border.color: root.page.foreground; radius: 3
    }
    MouseArea {
      id: pointer
      anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
      anchors.leftMargin: choice.island ? 0 : -3
      anchors.rightMargin: anchors.leftMargin
      onClicked: choice.clicked()
    }
  }

  // Share the output's artwork and metrics, not its hover or open state.
  component Preview: Item {
    readonly property var m: root.frames?.m
    readonly property real heat: 0
  }
  Component {
    id: menu
    Preview {
      LightEmblem { anchors.fill: parent; owner: root.controller.ownerWidget; cell: parent; ink: root.page.foreground }
    }
  }
  Component {
    id: media
    Preview {
      id: playback
      readonly property bool playing: !!root.frames?.cells.G9?.widget?.playing
      Repeater {
        model: 2
        Presentation.LightStroke {
          required property int index
          cell: playback; visible: playback.playing || !index
          dx: playback.playing ? (index ? 1 : -1) * m.pauseX : 0
          corners: playback.playing ? 0 : 1
          line: playback.playing ? m.pause : m.play
          glow: 'transparent'; halo: 'transparent'; body: 'transparent'
        }
      }
    }
  }
  Component {
    id: clock
    Caption {
      text: Qt.formatTime(root.frames?.cells.G8?.widget?.displayDate ?? new Date(), 'hh')
      horizontalAlignment: Text.AlignHCenter; font.pixelSize: 13
    }
  }
  Component {
    id: workspaces
    Preview {
      id: markers
      readonly property var widget: root.frames?.cells.G2?.widget
      readonly property bool numbers: widget?.workspaceService?.config?.v3LightStyle === 'numbers'
      Caption {
        visible: parent.numbers; anchors.centerIn: parent
        text: String(Math.max(1, parent.widget?.focusedWorkspaceId ?? 1))
      }
      Repeater {
        model: parent.numbers ? 0 : 3
        Presentation.LightStroke {
          required property int index
          cell: markers; dx: index ? index * 6 - 2 : -6; pen: 2
          line: index ? Qt.vector4d(-1,0,1,0) : Qt.vector4d(-3.5,0,3.5,0)
          lit: index ? .55 : 1
        }
      }
    }
  }
  Component {
    id: icon
    Preview {
      readonly property string unit: parent.unit
      Presentation.LightIcon {
        cell: parent; hot: false; zoom: .85
        kind: parent.unit === 'system' ? root.frames?.devices[root.reading('system', root.readings('system'))] ?? 'G12'
          : parent.unit === 'hardware' ? 'chip' : parent.unit === 'status' ? 'bell' : 'quick'
      }
    }
  }
  Component { id: unavailable; Caption { text: 'AI'; horizontalAlignment: Text.AlignHCenter } }
  Caption {
    text: 'LIGHT FRAMES'; opacity: .54; font.letterSpacing: 1; font.weight: Font.DemiBold
    font.pixelSize: root.captionSize; bottomPadding: root.spacing
  }
  TextMetrics { id: spaces; font.family: root.controller.marketFont; font.pixelSize: root.captionSize; text: 'Workspaces' }
  Row {
    width: root.width; height: Commons.Style.space(58)
    Repeater {
      model: root.units
      Choice {
        id: isle
        required property string modelData
        readonly property string mode: root.mode(modelData)
        width: root.width / root.units.length; height: parent.height
        island: true; selected: root.picked === modelData
        label: modelData === 'workspaces' && spaces.advanceWidth + 4 > width ? 'Spaces' : root.labels[modelData]
        Accessible.name: root.labels[modelData] + ', ' + root.labels[mode]
        onClicked: root.picked = modelData
        Canvas {
          anchors.horizontalCenter: parent.horizontalCenter
          width: 80; height: 80; scale: .5; y: -20
          readonly property var frame: root.frames?.p.frame
          readonly property var drawing: [isle.mode, frame, root.page.accent, root.page.foreground]
          onDrawingChanged: requestPaint()
          onPaint: {
            const c = getContext('2d')
            c.reset(); c.translate(40,40); c.scale(2,2); c.lineWidth = 1.6; c.lineCap = 'round'
            function arc(start, length) { c.beginPath(); c.arc(0,0,16,start,start+length); c.stroke() }
            c.strokeStyle = frame?.rail ?? root.page.foreground; c.globalAlpha = frame ? 1 : .18; arc(0,2*Math.PI)
            if (isle.mode === 'off') return
            c.strokeStyle = frame?.lit ?? root.page.accent
            c.globalAlpha = isle.mode === 'bright' ? 1 : isle.mode === 'dim' ? .5 : .8
            if (isle.mode === 'change') {
              for (let i=0; i<7; ++i) arc(-Math.PI/2+i*.62,.22)
            } else arc(-Math.PI/2,4.1)
          }
        }
        Loader {
          anchors.horizontalCenter: parent.horizontalCenter; width: 40; height: 40
          readonly property string unit: isle.modelData
          readonly property color ink: root.page.foreground
          active: !!root.frames && !root.frames.m.paper
          sourceComponent: {
            switch (unit) {
            case 'menu': return menu
            case 'ai': return root.frames?.cells.G7?.widget?.lightMark ?? unavailable
            case 'media': return media
            case 'clock': return clock
            case 'workspaces': return workspaces
            default: return icon
            }
          }
        }
      }
    }
  }
  Rectangle { width: root.width; height: 1; color: root.page.foreground; opacity: .13 }
  component Line: Item {
    required property string title
    width: root.width; height: Commons.Style.space(28)
    Caption { text: parent.title; height: parent.height; opacity: .54 }
  }
  Line {
    title: 'Light'
    Row {
      x: root.width * .13; anchors.verticalCenter: parent.verticalCenter; spacing: Commons.Style.space(20)
      Repeater {
        model: ['off','change','dim','bright']
        Choice {
          required property string modelData
          visible: root.service.frameMode(root.picked, modelData) === modelData
          label: root.labels[modelData]; selected: root.light === modelData
          onClicked: root.service.setArc(root.picked, 'light', modelData)
        }
      }
    }
    Choice {
      anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
      action: true; label: 'Use for all'
      onClicked: root.service.setArc('all', 'light', root.light)
    }
  }
  Line {
    title: 'Shows'
    Row {
      id: options
      x: root.width * .13; anchors.verticalCenter: parent.verticalCenter
      spacing: Commons.Style.space(root.sources.length > 3 ? 10 : 20)
      Caption { visible: root.sources.length <= 1; text: root.labels[root.current]; height: Commons.Style.space(23); opacity: .62 }
      Repeater {
        model: root.sources.length > 1 ? root.sources.length : 0
        Choice {
          required property int index
          readonly property string key: root.sources[index] ?? ''
          label: root.labels[key] ?? ''; selected: root.current === key
          onClicked: root.service.setArc(root.picked, 'source', key)
        }
      }
    }
    Caption {
      visible: root.light === 'change'; text: 'Lights briefly on a new reading'
      anchors.right: parent.right; height: parent.height; width: parent.width - options.x - options.width - root.spacing
      horizontalAlignment: Text.AlignRight; wrapMode: Text.WordWrap; font.pixelSize: root.captionSize; opacity: .54
    }
  }
}
