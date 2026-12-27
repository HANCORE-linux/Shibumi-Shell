pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "." as Light
import "../../core" as Core
import "Paper.js" as Paper

Item {
  id: root

  required property var bar
  required property var paletteTokens
  property var layoutSession: null
  property string screenName: ""

  // Snap the sheet and its ink together, including the right window's overhang.
  x: {
    if (!marks.paper || !parent) return 0
    const center = parent.x + width/2, dpr = Window.window?.devicePixelRatio ?? 1
    return Math.round(center*dpr)/dpr - center
  }
  readonly property var blocks: {
    const order = bar.layoutController.order, result = {}
    for (const key of ['left','center','right'])
      result[key] = order[key].filter(id => !id.startsWith('G:')).map(id => ({ id }))
    return result
  }
  // The slot belongs to the output, not the short-lived drawer. Only its
  // visual parent changes. Native anchors must outlive the drawer row.
  Loader { id: input; active: false; source: 'PluginClick.qml' }
  Item {
    id: parking
    visible: false
    Repeater {
      model: root.bar.unassignedLayoutEntries('left').concat(root.bar.unassignedLayoutEntries('center'),
        root.bar.unassignedLayoutEntries('right'), root.bar.nativeTrayEntries)
      delegate: Item {
        id: plugin
        required property var modelData
        property Item dock
        readonly property alias slot: slot
        readonly property string displayName: slot.fallbackTooltipText
        readonly property var widgetMetadata: slot.scopedMetadata ?? slot.moduleManifest?.barWidget
        readonly property var widget: slot.activeItem
        readonly property var popup: slot.compatibilityPanel instanceof PopupWindow ? slot.compatibilityPanel : null
        readonly property bool hasPanel: !!slot.compatibilityPanel || typeof widget?.openPanel === 'function'
          || typeof widget?.open === 'function'
        readonly property bool opened: !!(widget?.opened || widget?.popupOpen || slot.compatibilityPanel?.open)
        function openPanel(event) {
          if (typeof widget?.openPanel === 'function') widget.openPanel()
          else if (typeof widget?.open === 'function') widget.open()
          else if (slot.compatibilityPanel && !popup) slot.compatibilityPanel.open = true
          else {
            // Ui.WidgetButton exposes the same entry point as its MouseArea.
            const queue = [widget]
            for (let i = 0; i < queue.length && i < 256; ++i) {
              const w = queue[i]
              if (!w?.enabled || !w.visible) continue
              if (typeof w.triggerPress === 'function') return w.triggerPress(Qt.LeftButton)
              if (typeof w.click === 'function') return w.click()
              // MouseArea requires a real QQuickMouseEvent, not a JS record.
              if (w instanceof MouseArea) {
                if (event) return w.clicked(event)
                input.active = true
                return input.item.mouseClick(w, w.width / 2, w.height / 2, Qt.LeftButton, Qt.NoModifier, 0)
              }
              if (typeof w.pressed === 'function') return w.pressed(Qt.LeftButton)
              if (typeof w.clicked === 'function') return w.clicked()
              queue.push(...w.children)
            }
          }
        }
        Core.WidgetSlot {
          id: slot
          parent: plugin.dock ?? plugin
          bar: root.bar; screenName: root.screenName
          entry: plugin.modelData; region: 'G:' + moduleName
          transformOrigin: Item.TopLeft
          scale: Math.min(1, 120 / Math.max(1,width), 24 / Math.max(1,height))
          clip: true
        }
        Binding {
          target: plugin.widget; property: 'inTraySection'; value: true
          when: plugin.widget?.inTraySection !== undefined
        }
        Binding {
          target: slot.compatibilityPanel; property: 'anchorItem'; value: plugin.popup ? root.lightSurface?.trayAnchor : marks.traySign
          when: !!slot.compatibilityPanel && !!marks.traySign
        }
        Binding {
          target: slot.compatibilityPanel; property: 'gap'; value: 10
          when: slot.compatibilityPanel?.gap !== undefined
        }
        Binding {
          target: slot.compatibilityPanel; property: 'centerOnBar'; value: false
          when: slot.compatibilityPanel?.centerOnBar !== undefined
        }
      }
    }
  }
  readonly property int pivotIndex: blocks.center.findIndex(e => e.id === 'G8')
  readonly property alias lightSurface: surface.item
  Loader {
    id: surface
    sourceComponent: root.bar.activeStyle.tooltipSurfaceComponent
    onLoaded: item.anchor = root
  }
  readonly property alias signTokens: marks
  Light.SignTokens {
    id: marks
    palette: root.paletteTokens
    property Item traySign
    readonly property var plugins: Array.from(parking.children).filter(p => p.slot?.moduleEnabled)
    editing: !!root.layoutSession?.editing
    readonly property bool cutting: !editing && !!tools.item?.selected
    readonly property var lanesList: [top,before,clock,after,bottom]
    // A reorder reloads the sign slots and then the nested status providers.
    readonly property FrameAnimation reflow: FrameAnimation {
      onTriggered: if (currentFrame >= 2) { stop(); Qt.callLater(marks.settle) }
    }
    property real clockOffset: 0
    property var sheets: ({ runs: [], gaps: [] })
    function settle() {
      if (!root.parent || !root.visible || reflow.running || palette?.family !== 'v3') return
      if (!paper) {
        const layouts = lanesList.map(l => (l.block || l).layout)
        const room = root.height - 12 - layouts.reduce((n,l) => n + l.compactInk, 0)
        space = Math.max(.375, Math.min(1, room / layouts.reduce((n,l) => n + l.gaps, 16)))
        factor = 1
        const above = top.extent + air + before.extent + clock.pivot
        const below = bottom.extent + air + after.extent + clock.height - clock.pivot
        clockOffset = above + below > root.height ? 0 : Math.max(above, Math.min(Math.round(root.height/2), root.height - below)) - root.height/2
        sheets = islands(lanesList)
        return
      }
      const fit = Paper.fit(root.height, top.block.layout, before.block.layout,
        clock.layout, after.block.layout, bottom.block.layout)
      space = fit.k
      factor = fit.f
      clockOffset = fit.offset
      sheets = Paper.sheets(lanesList, space)
    }
    onPaperChanged: Qt.callLater(settle)
    onClockOffsetChanged: Qt.callLater(settle)
    onSpaceChanged: Qt.callLater(settle)
  }

  // The two halves of the centre scroll independently of the clock. Give
  // each occupied run room even when both want the entire half-screen.
  component Lane: Flickable {
    id: lane
    property alias block: strip
    property alias entries: strip.entries
    property real pad: 0
    property bool fromEnd: false
    readonly property real extent: strip.height + pad
    readonly property real end: contentHeight - height
    width: root.width
    contentHeight: Math.max(height, strip.height + pad)
    interactive: end > 0.001
    clip: interactive
    boundsBehavior: Flickable.StopAtBounds
    property real previousEnd: 0
    onEndChanged: if (height > 0) Qt.callLater(alignEnd)
    onContentYChanged: Qt.callLater(marks.settle)
    function alignEnd() {
      contentY = fromEnd && contentY >= previousEnd - 0.5 ? end : Math.min(end, contentY)
      previousEnd = end
    }
    Light.Block {
      id: strip
      viewport: lane
      bar: root.bar
      marks: root.signTokens
      screenName: root.screenName
      width: root.width
      y: lane.fromEnd ? lane.contentHeight - lane.pad - height : lane.pad
    }
  }
  onHeightChanged: Qt.callLater(marks.settle)
  onVisibleChanged: if (visible) Qt.callLater(marks.settle)
  readonly property alias frames: frameLayer.item
  Loader {
    id: frameLayer
    active: !marks.paper
    anchors.fill: parent
    sourceComponent: Light.Islands {
      m: marks; offset: root.parent.x; onRight: root.bar.position === 'right'
      hidden: root.bar.barHidden
    }
  }
  Loader {
    active: marks.paper
    anchors.fill: parent
    sourceComponent: Light.Sheets {
      palette: root.paletteTokens
      onRight: root.bar.position === 'right'
      k: marks.space
      center: root.parent.x + root.x + root.width / 2
      runs: marks.sheets.cells ? [] : marks.sheets.runs
      ink: lanes
      available: !!root.QsWindow.window?.visible && !root.QsWindow.window.underFullscreen
        && !root.bar.barHidden && !root.bar.sessionLocked && !marks.editing && !marks.cutting
        && !root.layoutSession?.active && !root.layoutSession?.returning && !marks.reflow.running
      occupied: tools.occupied || !!root.bar.shell?.isPluginOpen?.('omarchy.menu')
    }
  }
  Item {
    id: lanes
    anchors.fill: parent
    enabled: !marks.editing
    opacity: marks.paper && marks.editing && !marks.lifted ? .48 : 1
    readonly property real air: marks.air
    Lane {
      id: top
      entries: root.blocks.left
      pad: marks.paper ? 16 + 13 * marks.space : 6
      height: before.y - lanes.air
    }
    Lane {
      id: before
      entries: root.blocks.center.slice(0, root.pivotIndex)
      fromEnd: true
      y: clock.y - height
      height: Math.min(block.height, Math.max(clock.y / 2, clock.y - top.extent - lanes.air))
    }
    Light.Block {
      id: clock
      bar: root.bar
      screenName: root.screenName
      entries: [{ id: 'G8' }]
      continuation: before.block.height > 0
      width: parent.width
      marks: root.signTokens
      y: parent.height / 2 - pivot + marks.clockOffset
    }
    Lane {
      id: after
      entries: root.blocks.center.slice(root.pivotIndex + 1)
      block.continuation: clock.height > 0 || before.block.height > 0
      y: clock.y + clock.height
      readonly property real room: parent.height - y
      height: Math.min(block.height + pad, Math.max(room / 2, room - bottom.extent - lanes.air))
    }
    Lane {
      id: bottom
      entries: root.blocks.right
      fromEnd: true
      pad: marks.paper ? 16 + 5 * marks.space : 6
      y: after.y + after.height + lanes.air
      height: parent.height - y
    }
  }

  HoverHandler {
    id: observer
    enabled: !marks.editing && !root.bar.layoutController.activeLayoutProtected
  }
  Loader {
    id: tools
    anchors.fill: parent
    readonly property bool occupied: !!root.bar.activePopoutForScreen(root.screenName)
      || !!marks.opened || !!surface.item?.panel || !!surface.item?.popup || marks.plugins.some(p => p.opened)
    active: marks.editing || (observer.hovered && observer.enabled && root.QsWindow.window?.visible
      && !root.bar.barHidden && !root.bar.sessionLocked && !occupied)
    sourceComponent: Light.Editor {
      plate: root
      pointer: observer.point.position
      lanes: [top, before, after, bottom]
    }
  }

}
