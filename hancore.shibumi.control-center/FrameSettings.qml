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
    storage:'Storage', battery:'Battery', brightness:'Brightness', off:'Off', change:'On change', dim:'Dimmed', bright:'Bright',
    frames:'LIGHT FRAMES', spaces:'Spaces', light:'Light', edge:'Edge', source:'Shows',
    clear:'Clear', soft:'Soft', all:'Use for all', flash:'Lights briefly on a new reading'})
  readonly property real size: Math.min(Commons.Style.font.bodySmall * page.uiScale, width / 42)
  readonly property real captionSize: Math.min(Commons.Style.font.caption * page.uiScale, width / 48)
  property string picked: units[0]
  readonly property var sources: readings(picked)
  readonly property string current: reading(picked, sources)
  readonly property string light: mode(picked)
  spacing: Commons.Style.space(4)

  function mode(unit) { return unit === 'quick' ? arcs.quick?.ring ?? 'off' : arcs[unit]?.light ?? 'dim' }
  function edge(unit) { return arcs[unit]?.edge ?? service.frameEdge(unit) }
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
  component Ring: Canvas {
    required property string unit
    required property string light
    required property string edge
    required property bool small
    width: small ? 52 : 80; height: width; scale: .5
    readonly property var palette: root.frames?.p
    readonly property var frame: palette?.frame
    readonly property bool position: unit === 'workspaces' || unit === 'status'
    readonly property bool ring: unit === 'menu' || unit === 'quick'
    readonly property bool trackFlash: small && unit === 'media' && light === 'change' && root.current === 'track'
    readonly property var tile: small || unit === 'menu' ? null : root.frames?.tileFor(unit)
    readonly property color rail: tile?.rail ?? frame?.rail ?? palette?.track ?? root.page.foreground
    readonly property color ink: tile?.ink ?? frame?.lit ?? (position || ring ? palette?.hot : palette?.core) ?? root.page.foreground
    readonly property var drawing: [unit, light, edge, rail, ink, frame?.strength, frame?.flash, trackFlash,
      tile?.light, position && tile?.nearSign, position && tile?.bounds.w]
    onDrawingChanged: requestPaint()
    onPaint: {
      const c = getContext('2d'), r = small ? 11 : 16, turn = 2*Math.PI
      c.reset(); c.translate(width/2,height/2); c.scale(2,2); c.lineWidth = small ? 2 : 1.6
      function stroke(a,b,k) { c.globalAlpha = k; c.beginPath(); c.arc(0,0,r,a,b); c.stroke() }
      c.strokeStyle = rail
      stroke(0,turn,1)
      const change = small && light === 'change', soft = tile ? tile.light.w > 0 : edge === 'soft'
      const strength = tile ? tile.light.y : light === 'off' || (!small && unit !== 'menu') ? 0
        : light === 'bright' ? 1 : change ? frame?.flash ?? .9 : Math.max(position || ring ? .5 : .66, frame?.strength ?? 0)
      if (!strength) return
      c.strokeStyle = ink
      if (ring) {
        if (soft) {
          const fade = c.createLinearGradient(0,-12*r/13,0,4*r/13)
          fade.addColorStop(0,ink); fade.addColorStop(1,Qt.rgba(ink.r,ink.g,ink.b,0))
          c.strokeStyle = fade
        }
        return stroke(0,turn,strength)
      }
      if (tile && position) {
        // Project both sides of the island onto the circle at the same relative height.
        const sign = tile.nearSign, step = turn/128
        for (let i=0; i<128; ++i) {
          const y = Math.sin((i+.5)*step)*(13+tile.bounds.w)
          const d = Math.min(Math.max(sign.x-y,y-sign.y),Math.max(sign.z-y,y-sign.w))
          const k = soft ? Math.min(1,1-d/16) : Number(d <= 4)
          if (k > 0) stroke(i*step,(i+1)*step,strength*k)
        }
        return
      }
      const span = tile ? turn*tile.light.x : position ? (soft ? 2.5 : 1.5) : trackFlash ? turn : 4.1
      if (!span) return
      const start = -Math.PI/2 - (position ? span/2 : 0)
      const steps = change || soft ? 80 : 1
      const ramp = soft && tile ? Math.min(1,tile.light.x/.05) : 1
      if (steps === 1) c.lineCap = 'round'
      for (let i=0; i<steps; ++i) {
        const s = (i+.5)*span/steps
        if (change && s % .62 > .3) continue
        const fade = soft && !trackFlash ? Math.min(s,span-s)/(position ? .95 : Math.min(turn*.1,span/2)) : 1
        stroke(start+i*span/steps,start+(i+1)*span/steps,strength*ramp*ramp*(3-2*ramp)*Math.min(1,fade))
      }
    }
  }
  component Choice: Item {
    id: choice
    required property string label
    property bool selected: false
    property bool action: false
    property bool island: false
    property string field: ''
    property string key: ''
    readonly property bool sample: field === 'light' || field === 'edge'
    readonly property real lead: sample ? Math.min(35, root.width * .056) : 0
    signal clicked()
    implicitWidth: caption.implicitWidth + lead
    implicitHeight: Commons.Style.space(23)
    activeFocusOnTab: true
    Accessible.role: action ? Accessible.Button : Accessible.RadioButton
    Accessible.name: island ? label : [root.labels[root.picked], root.labels[field], label].join(' ')
    Accessible.checkable: !action
    Accessible.checked: selected
    Accessible.onPressAction: clicked()
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
    Keys.onSpacePressed: clicked()
    Keys.onRightPressed: nextItemInFocusChain(true).forceActiveFocus(Qt.TabFocusReason)
    Keys.onLeftPressed: nextItemInFocusChain(false).forceActiveFocus(Qt.BacktabFocusReason)
    Loader {
      active: choice.island || choice.sample
      x: ((choice.island ? choice.width : 26) - width)/2
      y: ((choice.island ? 40 : choice.height) - height)/2
      sourceComponent: Ring {
        small: !choice.island
        unit: small ? root.picked : choice.key
        light: choice.field === 'light' ? choice.key : small && root.light === 'off' ? 'dim' : root.mode(unit)
        edge: choice.field === 'edge' ? choice.key : root.edge(unit)
      }
    }
    Caption {
      id: caption
      anchors.horizontalCenter: parent.horizontalCenter; anchors.horizontalCenterOffset: choice.lead/2; anchors.bottom: parent.bottom
      height: choice.island ? Commons.Style.space(18) : parent.height
      font.pixelSize: choice.island ? root.captionSize : root.size
      text: choice.label
      color: choice.selected ? root.page.accent : root.page.foreground
      opacity: choice.selected || pointer.containsMouse || choice.activeFocus ? 1 : .62
    }
    Rectangle {
      anchors.horizontalCenter: caption.horizontalCenter; anchors.bottom: parent.bottom
      visible: choice.selected; color: root.page.accent
      width: choice.island ? Commons.Style.space(26) : caption.implicitWidth; height: Commons.Style.space(2)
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
      LightEmblem {
        anchors.fill: parent; owner: root.controller.ownerWidget; cell: parent
        ink: m.palette.signs?.sign ?? m.palette.core
      }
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
          track: root.frames?.cells.G9?.widget?.active === false
          lit: track ? 0 : 1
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
      text: root.frames?.cells.G8?.widget?.clockAnchor?.timeText?.split(':')[0] ?? Qt.formatTime(new Date(), 'hh')
      horizontalAlignment: Text.AlignHCenter; font.pixelSize: 13
    }
  }
  Component {
    id: workspaces
    Preview {
      id: markers
      readonly property var widget: root.frames?.cells.G2?.widget
      readonly property bool numbers: widget?.workspaceService?.config?.v3LightStyle === 'numbers'
      readonly property int current: widget ? Math.round(2*widget.focusedDisplayIndex / Math.max(1,widget.displayedWorkspaceIds.length-1)) : -1
      Caption {
        visible: parent.numbers; anchors.centerIn: parent
        text: String(Math.max(1, parent.widget?.focusedWorkspaceId ?? 1))
      }
      Repeater {
        model: parent.numbers ? 0 : 3
        Presentation.LightStroke {
          required property int index
          cell: markers; dx: (index-1)*6; pen: 2
          line: index === markers.current ? Qt.vector4d(-3.5,0,3.5,0) : Qt.vector4d(-1,0,1,0)
          lit: index === markers.current ? 1 : .55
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
        readonly property var live: parent.unit === 'status' ? root.frames?.cells.G3?.widget?.lightStatusIcon(kind)
          : root.frames?.cells[kind === 'chip' ? root.frames.tileFor('hardware')?.run?.key : kind]?.meter?.tagIcon
        level: live?.level ?? 1; detail: live?.detail ?? ''
        kind: parent.unit === 'system' ? root.frames?.devices[root.reading('system', root.readings('system'))] ?? 'G12'
          : parent.unit === 'hardware' ? 'chip' : parent.unit === 'quick' ? 'quick'
          : root.frames?.tileFor('status')?.source === 'updates' ? 'box' : 'bell'
      }
    }
  }
  Component { id: unavailable; Caption { text: root.labels.ai; horizontalAlignment: Text.AlignHCenter } }
  Caption {
    text: root.labels.frames; opacity: .54; font.letterSpacing: 1; font.weight: Font.DemiBold
    font.pixelSize: root.captionSize; bottomPadding: root.spacing
  }
  TextMetrics { id: spaces; font.family: root.controller.marketFont; font.pixelSize: root.captionSize; text: root.labels.workspaces }
  Row {
    width: root.width; height: Commons.Style.space(58)
    Repeater {
      model: root.units
      Choice {
        id: isle
        required property string modelData
        readonly property string mode: root.mode(modelData)
        width: root.width / root.units.length; height: parent.height
        island: true; key: modelData; selected: root.picked === modelData
        label: modelData === 'workspaces' && spaces.advanceWidth + 4 > width ? root.labels.spaces : root.labels[modelData]
        Accessible.name: root.labels[modelData] + ', ' + root.labels[mode]
        onClicked: root.picked = modelData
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
    id: line
    required property string field
    required property var options
    required property string current
    readonly property real first: width * .13
    readonly property real column: width * .185
    width: root.width; height: Commons.Style.space(field === 'source' ? 28 : 34)
    Caption { text: root.labels[line.field]; height: parent.height; opacity: .54 }
    Caption {
      visible: line.options.length < 2; x: line.first; height: parent.height
      text: root.labels[line.current]; opacity: .62
    }
    Row {
      x: line.first; anchors.verticalCenter: parent.verticalCenter
      spacing: line.field === 'source' ? root.width * .045 : 0
      Repeater {
        model: line.options.length > 1 ? line.options.length : 0
        Item {
          required property int index
          width: line.field === 'source' ? option.width : line.column; height: option.height
          Choice {
            id: option
            field: line.field; key: line.options[parent.index] ?? ''
            label: root.labels[key] ?? ''; selected: line.current === key
            onClicked: root.service.setArc(root.picked, field, key)
          }
        }
      }
    }
    Choice {
      visible: line.field !== 'source' && line.options.length > 1
      anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
      action: true; label: root.labels.all
      Accessible.name: root.labels[line.field] + ', ' + label
      onClicked: root.service.setArc('all', line.field, line.current)
    }
  }
  Line {
    field: 'light'; current: root.light
    options: ['off','change','dim','bright'].filter(mode => root.service.frameMode(root.picked, mode) === mode)
  }
  Line {
    field: 'edge'; current: root.edge(root.picked)
    options: ['clear','soft']
  }
  Line {
    field: 'source'; current: root.current; options: root.sources
    Caption {
      visible: root.light === 'change' && root.sources.length < 4; text: root.labels.flash
      anchors.right: parent.right; height: parent.height; width: parent.width - parent.first - Math.max(1,root.sources.length)*parent.column - root.spacing
      horizontalAlignment: Text.AlignRight; wrapMode: Text.WordWrap; font.pixelSize: root.captionSize; opacity: .54
    }
  }
}
