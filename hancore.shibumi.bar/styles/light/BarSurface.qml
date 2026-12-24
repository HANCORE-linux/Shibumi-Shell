pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "." as Light
import "../../core" as Core
import "Paper.js" as Paper

Rectangle {
  id: root

  required property var bar
  required property var paletteTokens
  property var layoutSession: null
  property string screenName: ""

  color: marks.paper ? 'transparent' : paletteTokens.plateFill
  border.width: marks.paper ? 0 : paletteTokens.pillBorderWidth
  border.color: paletteTokens.shellBorder

  // The input strip is the entire plate; never include the glow overhang.
  readonly property var blurRows: paletteTokens.glass && QsWindow.window && visible
    ? [{ x: parent.x, y: 0, width, height }] : undefined
  onBlurRowsChanged: paletteTokens.updateBlur(QsWindow.window, root, blurRows)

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
          target: slot.compatibilityPanel; property: 'gap'; value: 56 - root.width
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
    mini: false
    readonly property bool cramped: !paper && (top.extent + before.extent + clock.layout.anchor > root.height / 2
      || clock.layout.normal - clock.layout.anchor + after.extent + bottom.extent > root.height / 2)
    readonly property real gapTarget: paper ? .64 : fitGaps(after.room, after.pad, after.block.layout, bottom.block.layout)
    // A reorder reloads the sign slots and then the nested status providers.
    readonly property FrameAnimation reflow: FrameAnimation {
      onTriggered: if (currentFrame >= 2) { stop(); Qt.callLater(marks.settle) }
    }
    property real clockOffset: 0
    property var sheets: ({ runs: [], gaps: [] })
    function settle() {
      mini = cramped
      compactGapScale = gapTarget
      if (!paper || reflow.running) return
      const fit = Paper.fit(root.height, top.block.layout, before.block.layout,
        clock.layout, after.block.layout, bottom.block.layout)
      space = fit.k
      factor = fit.f
      clockOffset = fit.offset
      sheets = Paper.sheets([top,before,clock,after,bottom], space)
    }
    onPaperChanged: Qt.callLater(settle)
    onGapTargetChanged: Qt.callLater(settle)
    onCrampedChanged: Qt.callLater(settle)
  }

  // The two halves of the centre scroll independently of the clock. Give
  // each occupied run room even when both want the entire half-screen.
  component Lane: Flickable {
    id: lane
    property alias block: strip
    property alias entries: strip.entries
    property real pad: 0
    property bool fromEnd: false
    readonly property real extent: (marks.paper ? strip.height : strip.layout.normal) + pad
    readonly property real end: contentHeight - height
    width: root.width
    contentHeight: Math.max(height, strip.height + pad)
    interactive: end > 0.001
    clip: interactive
    boundsBehavior: Flickable.StopAtBounds
    property real previousEnd: 0
    onEndChanged: if (height > 0) Qt.callLater(alignEnd)
    onContentYChanged: if (marks.paper) Qt.callLater(marks.settle)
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
  onHeightChanged: if (marks.paper) Qt.callLater(marks.settle)
  Loader {
    active: marks.paper
    anchors.fill: parent
    sourceComponent: Light.Sheets {
      palette: root.paletteTokens
      onRight: root.bar.position === 'right'
      k: marks.space
      runs: marks.sheets.runs
      ink: lanes
    }
  }
  Item {
    id: lanes
    anchors.fill: parent
    enabled: !marks.editing
    opacity: marks.paper && marks.editing && !marks.lifted ? .48 : 1
    readonly property real air: marks.paper ? marks.air : 0
    Lane {
      id: top
      entries: root.blocks.left
      pad: marks.paper ? 16 + 13 * marks.space : marks.start - marks.startAbove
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
      y: parent.height / 2 - pivot + (marks.paper ? marks.clockOffset : 0)
    }
    Lane {
      id: after
      entries: root.blocks.center.slice(root.pivotIndex + 1)
      block.continuation: clock.height > 0 || before.block.height > 0
      pad: !marks.paper && clock.height ? marks.mediaGap - marks.mediaAbove - marks.clockPad : 0
      y: clock.y + clock.height
      readonly property real room: parent.height - y
      height: Math.min(block.height + pad, Math.max(room / 2, room - bottom.extent - lanes.air))
    }
    Lane {
      id: bottom
      entries: root.blocks.right
      fromEnd: true
      pad: marks.paper ? 16 + 5 * marks.space : marks.foot
      y: after.y + after.height + lanes.air
      height: parent.height - y
    }
  }

  HoverHandler {
    id: observer
    enabled: marks.paper && !marks.editing && !root.bar.layoutController.activeLayoutProtected
  }
  Loader {
    id: tools
    anchors.fill: parent
    active: marks.editing || (observer.hovered && observer.enabled && root.QsWindow.window?.visible
      && !root.bar.barHidden && !root.bar.sessionLocked && !root.bar.activePopoutForScreen(root.screenName)
      && !marks.opened && !surface.item?.panel && !surface.item?.popup && !marks.plugins.some(p => p.opened))
    sourceComponent: Light.Editor {
      plate: root
      pointer: observer.point.position
      lanes: [top, before, after, bottom]
    }
  }

  // Edge profile of the prototype's 14px blur, offset two pixels inward.
  Rectangle {
    id: shadow
    visible: !marks.paper && root.paletteTokens.castShadow
    readonly property color tint: root.paletteTokens.shade
    function fade(a) { return Qt.rgba(tint.r, tint.g, tint.b, tint.a * a) }
    readonly property bool onRight: root.bar.position === "right"
    x: onRight ? -width : root.width
    width: 22
    height: root.height
    rotation: onRight ? 180 : 0
    gradient: Gradient {
      orientation: Gradient.Horizontal
      GradientStop { position: 0; color: shadow.fade(0.61) }
      GradientStop { position: 0.3; color: shadow.fade(0.26) }
      GradientStop { position: 0.6; color: shadow.fade(0.055) }
      GradientStop { position: 1; color: shadow.fade(0) }
    }
  }
}
