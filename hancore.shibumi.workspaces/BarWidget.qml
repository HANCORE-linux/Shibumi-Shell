pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Window
import QtQuick.Shapes
import Quickshell
import qs.Commons as Commons
import qs.Ui as Ui
import "../hancore.shibumi.state/runtime" as SuiteRuntime
import "../hancore.shibumi.state/lib/presentation" as Presentation

Ui.Panel {
  id: root

  moduleName: "hancore.shibumi.workspaces"
  manageIpc: false
  Presentation.HostTokens { id: hostTokens; bar: root.bar; serviceShell: suiteShell }
  SuiteRuntime.HostShell { id: suiteShell; host: root.bar ? root.bar.shell : null }
  // Preserve the eager renderer's initial logical width while WidgetSlot
  // injects its host. Paint creation must not choose another width history.
  property string initialRenderStyle: renderStyle
  property bool paintReady: false
  property url panelSource: Qt.resolvedUrl("WorkspacePanel.qml")
  property var workspaceService: suiteShell.serviceFor("hancore.shibumi.workspaces")
  readonly property var stateService: suiteShell.serviceFor("hancore.shibumi.state")
  readonly property var tokens: bar && "visualTokens" in bar
    && bar.visualTokens ? bar.signPalette ?? bar.visualTokens : hostTokens
  readonly property color widgetInk: tokens
    && typeof tokens.widgetContentColor === "function"
    ? tokens.widgetContentColor(settings,
      bar ? bar.urgent : Commons.Color.accent)
    : (bar ? bar.urgent : Commons.Color.accent)
  readonly property bool perMonitorWorkspaces: workspaceService
    && workspaceService.perMonitorWorkspaces === true
  readonly property var monitor: perMonitorWorkspaces
    ? workspaceService.monitorFor(root.QsWindow.window ? root.QsWindow.window.screen : null) : null
  readonly property string monitorName: monitor ? monitor.name : ""
  readonly property int monitorBlock: perMonitorWorkspaces
    ? workspaceService.blockForMonitor(monitor) : 0
  readonly property var workspaceIds: !workspaceService ? [] : perMonitorWorkspaces
    ? workspaceService.workspaceIdsForMonitor(monitor) : workspaceService.visibleWorkspaceIds
  readonly property string displayMode: String(
    setting("displayMode", setting("compact", false) ? "icon" : "full"))
  readonly property bool iconOnly: tokens.v2Shell !== true
    && displayMode === "icon-only"
  readonly property bool compact: displayMode === "icon"
  readonly property string workspaceStyle: workspaceService
    ? workspaceService.style : "default"
  readonly property bool v2Mode: bar && bar.layoutController
    ? bar.layoutController.v2Mode === true : false
  readonly property var light: tokens.lightFor?.(root) ?? null
  readonly property string renderStyle: light || iconOnly ? "default"
    : displayMode === "icon" ? "rings"
    : displayMode === "text" ? "numbers" : workspaceStyle
  // V1 keeps the original QS Rise radius contract. The later V2 renderer has
  // fixed marker geometry and must not inherit the V1 Radius 12/6 setting.
  readonly property real numberMarkerRadius: v2Mode
    ? Commons.Style.space(10)
    : tokens && tokens.presentation
      && tokens.presentation.radius === "small"
        ? Commons.Style.space(5) : Commons.Style.space(10)
  readonly property real frameMarkerRadius: v2Mode
    ? Commons.Style.space(5)
    : (tokens ? tokens.pillRadius : Commons.Style.space(12)) - Commons.Style.space(3)
  readonly property var extraSpaces: light ? workspaceService?.sideWorkspaces?.(monitorName) : null
  readonly property var displayedWorkspaceIds: {
    if (light) return workspaceIds.concat(Object.keys(extraSpaces || {}).map(Number).filter(id => !workspaceIds.includes(id)))
    if (displayMode === "full" || iconOnly) return workspaceIds
    for (var index = 0; index < workspaceIds.length; index++) {
      if (workspaceState(workspaceIds[index]).focused)
        return [workspaceIds[index]]
    }
    return workspaceIds.length > 0 ? [workspaceIds[0]] : []
  }
  readonly property int renderedWorkspaceCount: light ? displayedWorkspaceIds.length : workspaceRepeater.count
  readonly property var panelItem: panelLoader.item
  readonly property bool panelLoaded: panelLoader.item !== null
  readonly property bool panelLoaderReady: panelLoader.item
    ? panelLoader.item.ready === true : false
  readonly property int workspacePadding: tokens
    ? tokens.workspacePillPadding(renderStyle) : 4
  readonly property bool tightRings: tokens && tokens.inkSpacing === true && renderStyle === "rings"
  readonly property int workspaceGap: renderStyle === "rings"
    ? tightRings ? 0 : Commons.Style.space(3)
    : renderStyle === "aurora" ? Commons.Style.space(4)
    : renderStyle === "pacman" ? Commons.Style.space(2)
    : tokens ? tokens.contentGap : Commons.Style.space(5)
  readonly property int focusedDisplayIndex: {
    if (light && signs.item) return signs.item.marks.findIndex(info => info.focused)
    for (var index = 0; index < displayedWorkspaceIds.length; index++) {
      if (workspaceState(displayedWorkspaceIds[index]).focused) return index
    }
    return -1
  }
  readonly property int focusedWorkspaceId: focusedDisplayIndex >= 0
    ? Number(displayedWorkspaceIds[focusedDisplayIndex]) || -1 : -1
  readonly property bool v1CustomToneActive: !!(tokens
    && tokens.v2Shell !== true
    && typeof tokens.widgetHasFill === "function"
    && tokens.widgetHasFill(settings))
  readonly property color pacmanActiveColor: v1CustomToneActive || tokens.clear ? widgetInk
    : paletteColor("color03", tokens && tokens.seal !== undefined
      ? tokens.seal : widgetInk)
  readonly property color pacmanOccupiedColor: widgetInk
  readonly property color pacmanEmptyColor: widgetInk
  readonly property color workspaceHoverColor: (tokens.clear || (tokens
    && typeof tokens.widgetHasFill === "function" && tokens.widgetHasFill(settings))
    || Qt.colorEqual(paletteColor("color03", widgetInk), widgetInk))
      ? Qt.rgba(widgetInk.r, widgetInk.g, widgetInk.b, 0.72)
      : paletteColor("color03", widgetInk)
  readonly property color pacmanHoverColor: widgetInk
  property int pacmanLastFocusedWorkspaceId: -1
  property int pacmanTargetWorkspaceId: -1
  property bool pacmanTraveling: false
  property real pacmanMouthClosure: 0
  property int pacmanTravelDirection: 1
  property int pacmanTravelSteps: 1
  property real pacmanTravelFromX: 0
  property real pacmanTravelTargetX: 0
  property real pacmanTravelX: 0
  property real pacmanEatProgress: 0
  readonly property int pacmanTravelDuration:
    Math.min(720, 320 + pacmanTravelSteps * 100)
  readonly property int pacmanBiteCount:
    Math.max(3, Math.min(5, pacmanTravelSteps + 2))
  readonly property int pacmanBiteHalfDuration: Math.max(60,
    Math.round(pacmanTravelDuration / (pacmanBiteCount * 2)))
  readonly property real pacmanMaxMouthClosure: 0.82
  readonly property int pacmanEatDuration: 240
  readonly property int pacmanEatLeadIn:
    Math.max(0, pacmanTravelDuration - pacmanEatDuration)
  readonly property var frameTarget: {
    void(renderedWorkspaceCount)
    return focusedDisplayIndex >= 0
      ? workspaceRepeater.itemAt(focusedDisplayIndex) : null
  }
  // Row publishes the combined width at layout, after the cells have advanced
  // together. Summing each animated width in a binding exposes intermediate
  // grow/shrink values and needlessly relayouts the entire bar twice per tick.
  readonly property real workspaceContentWidth: {
    if (root.Window.window) return workspaceRow.implicitWidth
    // Detached components have no scene-graph polish to update a positioner.
    // Preserve their logical geometry until they are attached to a window.
    void(displayedWorkspaceIds)
    void(renderStyle)
    var total = 0
    var visibleCount = 0
    for (var i = 0; i < workspaceRepeater.count; i++) {
      var item = workspaceRepeater.itemAt(i)
      if (!item || item.implicitWidth <= 0) continue
      total += item.implicitWidth
      visibleCount++
    }
    return total + Math.max(0, visibleCount - 1) * workspaceGap
  }

  visible: workspaceService !== null
  implicitWidth: !visible ? 0 : light ? bar.barSize : workspaceSurface.implicitWidth
  readonly property var cursor: signs.item?.cursor
  implicitHeight: !visible ? 0 : light ? signs.implicitHeight : bar ? bar.barSize : 28

  // The three width-animated paints are centered in untransformed cell
  // containers. Share the module-to-scene mapping instead of walking the same
  // ancestors separately for every marker on every width-animation frame.
  function markerShiftX(cell, x) {
    const left = workspaceRow.x + cell.x + x
    return surfaceInk.snapX(left) - left
  }

  function markerShiftY(y, height) {
    return surfaceInk.rectangleY(height) - workspaceRow.y - y
  }

  function activateWorkspace(id) {
    if (!workspaceService) return false
    if (extraSpaces?.[id]) return workspaceService.sideWorkspaces(monitorName, id)
    if (perMonitorWorkspaces && monitorName !== ""
        && workspaceService.blockOf(id) === monitorBlock)
      return workspaceService.focusSlot(workspaceService.slotOf(id), monitorName)
    return workspaceService.focusWorkspace(id)
  }

  property real wheelAccumulator: 0

  function scrollWorkspaces(delta) {
    const wheel = Commons.Util.wheelSteps(wheelAccumulator, delta)
    wheelAccumulator = wheel.remainder
    if (!wheel.steps) return
    const ids = light ? displayedWorkspaceIds : workspaceIds
    const index = light ? focusedDisplayIndex : ids.indexOf(focusedWorkspaceId)
    if (!light && index < 0) return
    const next = Commons.Util.clamp(index - wheel.steps, 0, ids.length - 1)
    if (next !== index) activateWorkspace(ids[next])
  }

  function workspaceLabel(id) {
    if (extraSpaces?.[id]) return extraSpaces[id].name
    return perMonitorWorkspaces ? workspaceService.slotOf(id) : id
  }

  function paletteColor(id, fallback) {
    return stateService && typeof stateService.paletteColor === "function"
      ? stateService.paletteColor(id) : fallback
  }

  function workspaceCell(id) {
    for (var index = 0; index < workspaceRepeater.count; index++) {
      const item = workspaceRepeater.itemAt(index)
      if (item && Number(item.modelData) === Number(id)) return item
    }
    return null
  }

  function workspaceCellIndex(id) {
    for (var index = 0; index < workspaceRepeater.count; index++) {
      const item = workspaceRepeater.itemAt(index)
      if (item && Number(item.modelData) === Number(id)) return index
    }
    return -1
  }

  function pacmanCenterX(id) {
    const item = workspaceCell(id)
    return item ? workspaceRow.x + item.x + item.width / 2 : -1
  }

  function finishPacmanTravel() {
    pacmanTraveling = false
    pacmanMouthClosure = 0
    pacmanEatProgress = 0
    pacmanTargetWorkspaceId = -1
  }

  function resetPacmanTravel() {
    pacmanTravel.stop()
    finishPacmanTravel()
    pacmanLastFocusedWorkspaceId = focusedWorkspaceId
  }

  function beginPacmanTravel(sourceId, targetId) {
    if (renderStyle !== "pacman" || focusedWorkspaceId !== targetId) {
      resetPacmanTravel()
      return false
    }
    // A live V1/V2 or spacing change can leave freshly rebound Row delegates
    // at x=0 until the next polish pass. Resolve the positioner synchronously
    // before measuring the travel path so a valid focus change is not mistaken
    // for a zero-distance transition.
    if (typeof workspaceRow.forceLayout === "function")
      workspaceRow.forceLayout()
    const interrupted = pacmanTraveling
    const currentX = pacmanTravelX
    const sourceX = interrupted ? currentX : pacmanCenterX(sourceId)
    const targetX = pacmanCenterX(targetId)
    if (sourceX < 0 || targetX < 0 || sourceX === targetX) {
      finishPacmanTravel()
      return false
    }
    pacmanTravel.stop()
    pacmanTravelFromX = sourceX
    pacmanTravelTargetX = targetX
    pacmanTravelX = sourceX
    pacmanTravelDirection = targetX >= sourceX ? 1 : -1
    const sourceIndex = workspaceCellIndex(sourceId)
    const targetIndex = workspaceCellIndex(targetId)
    pacmanTravelSteps = sourceIndex >= 0 && targetIndex >= 0
      ? Math.max(1, Math.abs(targetIndex - sourceIndex)) : 1
    pacmanTargetWorkspaceId = targetId
    pacmanEatProgress = 0
    pacmanMouthClosure = 0
    pacmanTraveling = true
    pacmanTravel.restart()
    return true
  }

  function observePacmanFocus() {
    const targetId = focusedWorkspaceId
    if (targetId < 1) return
    if (renderStyle !== "pacman" || pacmanLastFocusedWorkspaceId < 1) {
      resetPacmanTravel()
      pacmanLastFocusedWorkspaceId = targetId
      return
    }
    if (targetId === pacmanLastFocusedWorkspaceId) return
    const sourceId = pacmanLastFocusedWorkspaceId
    pacmanLastFocusedWorkspaceId = targetId
    Qt.callLater(function() { if (root) root.beginPacmanTravel(sourceId, targetId) })
  }

  function workspaceState(id) {
    if (extraSpaces?.[id]) return extraSpaces[id]
    const info = workspaceService ? workspaceService.workspaceState(id)
      : ({ id: Number(id) || 0, focused: false, occupied: false, windowCount: 0 })
    if (!perMonitorWorkspaces) return info
    return {id: info.id, focused: !!monitor && info.id === monitor.activeId,
      occupied: info.occupied, urgent: info.urgent, windowCount: info.windowCount}
  }

  function workspaceTooltip(id) {
    const info = workspaceState(id)
    const windows = info.windowCount === 1 ? "1 window"
      : info.windowCount + " windows"
    return "Workspace " + workspaceLabel(info.id) + " · " + windows
      + " · Right-click for workspace panel"
  }

  function syncPanelLoader() {
    if (!opened || !workspaceService) {
      panelLoader.source = ""
      return
    }
    panelLoader.setSource(panelSource, {
      anchorItem: light ? signs : workspaceSurface,
      bar: Qt.binding(function() { return root.bar }),
      ownerWidget: root,
      workspaceService: Qt.binding(function() { return root.workspaceService })
    })
  }

  onWorkspaceServiceChanged: {
    if (!workspaceService) {
      if (opened) close()
      syncPanelLoader()
    } else if (opened && !panelLoader.item) syncPanelLoader()
  }
  onOpenedChanged: syncPanelLoader()
  onFocusedWorkspaceIdChanged: observePacmanFocus()
  onRenderStyleChanged: { frameMotion.placed = false; resetPacmanTravel() }
  onFrameTargetChanged: if (!frameTarget) frameMotion.placed = false
  Component.onCompleted: {
    initialRenderStyle = renderStyle
    pacmanLastFocusedWorkspaceId = focusedWorkspaceId
    Qt.callLater(function() { if (root) root.paintReady = true })
  }

  Item {
    id: workspaceSurface
    visible: !root.light
    Presentation.BarInk { id: surfaceInk; target: workspaceSurface }
    anchors.centerIn: parent
    implicitWidth: root.workspaceContentWidth + 2 * root.workspacePadding
      - 2 * workspaceRow.edgeSlack
    implicitHeight: root.bar ? root.bar.barSize : Commons.Style.space(28)
    width: implicitWidth
    height: implicitHeight

    Presentation.PillSurface {
      id: workspacePill
      tokenSource: root.tokens
      bar: root.bar
      settings: root.settings
      v1AppearanceEnabled: true
      anchors.fill: parent
      anchors.topMargin: Math.round((parent.height - root.tokens.pillHeight) / 2)
      // Keep V1's exact pill height when the bar/pill difference is odd.
      // Two rounded margins otherwise eat the bottom pixel (35 - 6 - 6 = 23).
      // V2 retains its existing, hidden native-pill geometry.
      anchors.bottomMargin: root.v2Mode
        ? Math.round((parent.height - root.tokens.pillHeight) / 2)
        : parent.height - root.tokens.pillHeight - anchors.topMargin
    }

    Presentation.BarMouseArea {
      bar: root.bar
      anchors.fill: parent
      acceptedButtons: Qt.RightButton
      cursorShape: Qt.PointingHandCursor
      onActivated: root.toggle()
      onWheel: event => root.scrollWorkspaces(event.angleDelta.y)
    }

    Item {
      id: frameMotion
      property bool placed: false
      z: 0
      visible: root.renderStyle === "rings" && root.frameTarget !== null
      // Use resident animated cell geometry and the logical frame size.
      readonly property real gridX: workspaceRow.x + (root.frameTarget ? root.frameTarget.x : 0)
        + (root.frameTarget ? (root.frameTarget.implicitWidth
          - Commons.Style.space(18)) / 2 : 0)
      // Snap the destination, not the intermediate frames of the animation.
      readonly property bool snap: !root.v2Mode && root.renderStyle === "rings" && surfaceInk.enabled
      x: snap ? surfaceInk.snapX(gridX) : gridX
      anchors.verticalCenter: parent.verticalCenter
      width: Commons.Style.space(18)
      height: width
      onXChanged: {
        if (placed || root.renderStyle !== "rings" || !root.frameTarget) return
        const cells = Array.from(workspaceRow.children)
          .filter(item => item.visible && item.implicitWidth > 0)
        if (cells.length === root.displayedWorkspaceIds.length
            && cells.every((item, index) =>
              Math.abs(item.implicitWidth - Commons.Style.space(20)) < 1e-7
              && Math.abs(item.width - item.implicitWidth) < 1e-7
              && Math.abs(item.x - index * (item.width + workspaceRow.spacing)) < 1e-7))
          placed = true
      }

      Behavior on x {
        enabled: frameMotion.placed
        NumberAnimation { duration: 190; easing.type: Easing.OutCubic }
      }

      Loader {
        id: frameLoader
        // Qt rounds the fractional Wayland buffer height up to a whole row.
        readonly property real rows: frameMotion.snap && Window.window ? Window.window.height * surfaceInk.dpr : 0
        readonly property real yDpr: rows ? Math.ceil(rows) / Window.window.height : surfaceInk.dpr
        y: {
          if (!frameMotion.snap) return 0
          const top = surfaceInk.origin.y + surfaceInk.centerY - height * bufferScale.yScale / 2
          return Math.round(top * yDpr) / yDpr - surfaceInk.origin.y - frameMotion.y
        }
        width: frameMotion.snap ? surfaceInk.rasterExtent(parent.width) : parent.width
        height: width
        transform: Scale { id: bufferScale; yScale: surfaceInk.dpr / frameLoader.yDpr }
        active: root.renderStyle === "rings"
        sourceComponent: root.v2Mode ? nativeFrame : roundFrame
        Component {
          id: roundFrame
          Rectangle {
            color: "transparent"
            border.color: root.widgetInk
            border.width: 1
            border.pixelAligned: false
            layer.enabled: true
            layer.smooth: true
            radius: root.frameMarkerRadius < frameMotion.width / 2 ? root.frameMarkerRadius : width / 2
            antialiasing: true
          }
        }
        Component { id: nativeFrame; Shape {
        id: frameShape
        anchors.fill: parent
        antialiasing: true
        preferredRendererType: Shape.CurveRenderer
        layer.enabled: true
        layer.samples: 8
        layer.smooth: true
        layer.mipmap: true
        layer.textureSize: Qt.size(
          Math.ceil(width * 4), Math.ceil(height * 4))
        readonly property real r: root.frameMarkerRadius

        ShapePath {
          strokeColor: root.widgetInk
          strokeWidth: 1
          fillColor: "transparent"
          capStyle: ShapePath.FlatCap
          joinStyle: ShapePath.RoundJoin
          startX: frameShape.r
          startY: 0.5
          PathLine { x: frameShape.width - frameShape.r; y: 0.5 }
          PathQuad {
            x: frameShape.width - 0.5
            y: frameShape.r
            controlX: frameShape.width - 0.5
            controlY: 0.5
          }
          PathLine {
            x: frameShape.width - 0.5
            y: frameShape.height - frameShape.r
          }
          PathQuad {
            x: frameShape.width - frameShape.r
            y: frameShape.height - 0.5
            controlX: frameShape.width - 0.5
            controlY: frameShape.height - 0.5
          }
          PathLine { x: frameShape.r; y: frameShape.height - 0.5 }
          PathQuad {
            x: 0.5
            y: frameShape.height - frameShape.r
            controlX: 0.5
            controlY: frameShape.height - 0.5
          }
          PathLine { x: 0.5; y: frameShape.r }
          PathQuad {
            x: frameShape.r
            y: 0.5
            controlX: 0.5
            controlY: 0.5
          }
        }
        }
      }
      }
    }

    Row {
      id: workspaceRow
      z: 1
      anchors.centerIn: parent
      anchors.alignWhenCentered: !root.tightRings
      // Reserve the same 12 px of ink in each outer 20 px cell, regardless of focus.
      readonly property real edgeSlack: root.tightRings && root.displayedWorkspaceIds.length
        ? (Commons.Style.space(20) - Commons.Style.space(12)) / 2 : 0
      spacing: root.workspaceGap
      width: root.Window.window ? implicitWidth : root.workspaceContentWidth
      onPositioningComplete: {
        if (root.renderStyle === "rings" && root.frameTarget
            && Array.from(children).filter(item => item.visible && item.implicitWidth > 0)
              .every(item => Math.abs(item.implicitWidth - Commons.Style.space(20)) < 1e-7))
          frameMotion.placed = true
      }

      Repeater {
        id: workspaceRepeater
        model: root.light ? [] : root.displayedWorkspaceIds

        delegate: Item {
          id: cell
          required property int modelData
          readonly property var workspaceInfo: root.workspaceState(modelData)
          readonly property bool focused: workspaceInfo.focused === true
          readonly property bool occupied: workspaceInfo.occupied === true
          readonly property bool empty: !focused && !occupied
          readonly property int numberWidth: Commons.Style.space(20)

          // Paint is disposable; focus/hover animation history belongs to the cell.
          property real defaultHaloWidth: Commons.Style.space(focused ? 34 : 16)
          property real defaultMarkerWidth: Commons.Style.space(focused ? 26 : 8)
          property alias magicColor: colorState.magicColor
          property alias kanjiColor: colorState.kanjiColor
          property real hoverPhase: root.renderStyle !== "pacman" && cellPointer.containsMouse ? 1 : 0
          Behavior on hoverPhase { NumberAnimation { duration: 120 } }
          function tintColor(base) {
            if (root.tokens.clear && workspaceInfo.urgent) return Commons.Util.alpha(root.tokens.clearWarning, base.a)
            const amount = hoverPhase
            if (amount === 0) return base
            const tint = root.workspaceHoverColor
            return Qt.rgba(base.r * (1 - amount) + tint.r * amount,
              base.g * (1 - amount) + tint.g * amount,
              base.b * (1 - amount) + tint.b * amount,
              base.a * (1 - amount) + tint.a * amount)
          }
          property real ringOpacity: focused ? 1 : occupied ? 0.64 : 0.24
          property real auroraWidth: Commons.Style.space(focused ? 32 : 10)
          property real auroraMarkerWidth: Commons.Style.space(focused ? 28 : occupied ? 6 : 4)
          property real auroraMarkerHeight: Commons.Style.space(focused ? 3 : occupied ? 6 : 4)
          property real auroraOpacity: focused ? 0.92 : occupied ? 0.62 : 0.18
          Behavior on defaultHaloWidth { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
          Behavior on defaultMarkerWidth { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
          Item {
            id: colorState
            property color magicColor: Qt.rgba(root.widgetInk.r, root.widgetInk.g,
              root.widgetInk.b, cell.focused ? 1 : cell.occupied ? 0.7 : 0.3)
            property color kanjiColor: Qt.rgba(root.widgetInk.r, root.widgetInk.g,
              root.widgetInk.b, cell.focused ? 1 : cell.occupied ? 0.7 : 0.3)
            Behavior on magicColor { enabled: root.bar?.foregroundAnimationEnabled !== false; ColorAnimation { duration: 200 } }
            Behavior on kanjiColor { enabled: root.bar?.foregroundAnimationEnabled !== false; ColorAnimation { duration: 200 } }
          }
          Behavior on ringOpacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
          Behavior on auroraWidth { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
          Behavior on auroraMarkerWidth { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
          Behavior on auroraMarkerHeight { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
          Behavior on auroraOpacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

          readonly property string geometryStyle: root.paintReady
            ? root.renderStyle : root.initialRenderStyle
          implicitWidth: geometryStyle === "numbers" ? Commons.Style.space(22)
            : geometryStyle === "kanji" ? Commons.Style.space(22)
            : geometryStyle === "magic"
              ? Commons.Style.space(focused ? 20 : 18)
            : geometryStyle === "rings" ? Commons.Style.space(20)
            : geometryStyle === "aurora"
              ? Commons.Style.space(focused ? 34 : 12)
            : geometryStyle === "pacman"
              ? Commons.Style.space(22)
            : Commons.Style.space(focused ? 32 : 16)
          implicitHeight: workspaceSurface.height

          Behavior on implicitWidth {
            NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
          }

          // Keep the cell and pointer resident; load only the selected paint.
          Loader {
            anchors.fill: parent
            active: root.renderStyle === "default"
            sourceComponent: Component { Item {
              anchors.fill: parent
          Rectangle {
            id: defaultHalo
            transform: Translate {
              x: surfaceInk.enabled ? root.markerShiftX(cell, defaultHalo.x) : 0
              y: surfaceInk.enabled ? root.markerShiftY(defaultHalo.y, defaultHalo.height) : 0
            }
            visible: root.renderStyle === "default"
            anchors.centerIn: parent
            width: cell.defaultHaloWidth
            height: Commons.Style.space(16)
            radius: height / 2
            color: Qt.rgba(root.widgetInk.r, root.widgetInk.g,
              root.widgetInk.b,
              cell.focused ? 0.20 : cell.occupied ? 0.18 : 0.06)
          }

          Rectangle {
            id: defaultMarker
            transform: Translate {
              x: surfaceInk.enabled ? root.markerShiftX(cell, defaultMarker.x) : 0
              y: surfaceInk.enabled ? root.markerShiftY(defaultMarker.y, defaultMarker.height) : 0
            }
            visible: root.renderStyle === "default"
            anchors.centerIn: parent
            width: cell.defaultMarkerWidth
            height: Commons.Style.space(8)
            radius: height / 2
            color: cell.tintColor(cell.focused || cell.occupied
              ? root.widgetInk : Qt.rgba(root.widgetInk.r,
                root.widgetInk.g, root.widgetInk.b, 0.25))
          }

            } }
          }

          Loader {
            anchors.fill: parent
            active: root.renderStyle === "numbers"
            sourceComponent: Component { Item {
              anchors.fill: parent
          Item {
            id: numberMarker
            Presentation.BarInk { id: numberInk; target: numberMarker }
            property alias inkOffsetX: numberTranslation.x
            readonly property real inkOffsetY: numberInk.enabled ? numberInk.rectangleY(height) : 0
            transform: Translate {
              id: numberTranslation
              x: numberInk.enabled ? numberInk.snapX(0) : 0
              y: numberMarker.inkOffsetY
            }
            visible: root.renderStyle === "numbers"
            anchors.centerIn: parent
            width: cell.numberWidth
            height: Commons.Style.space(20)
            Rectangle {
              width: parent.width; height: parent.height
              y: root.v2Mode || !numberInk.enabled ? 0 : numberInk.snapY(surfaceInk.origin.y + workspacePill.y
                + (workspacePill.height - height) / 2 - numberInk.origin.y) - numberMarker.inkOffsetY
              radius: root.numberMarkerRadius
              color: Qt.rgba(root.widgetInk.r, root.widgetInk.g, root.widgetInk.b,
                cell.focused ? 0.30 : cell.occupied ? 0.12 : 0.04)
            }

            Presentation.IconText {
              barText: true
              anchors.centerIn: parent
              text: root.workspaceLabel(cell.modelData)
              color: cell.tintColor(cell.focused ? root.widgetInk
                : Qt.rgba(root.widgetInk.r, root.widgetInk.g,
                  root.widgetInk.b, cell.occupied ? 0.5 : 0.28))
              font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
              font.pixelSize: cell.focused
                ? Commons.Style.font.subtitle : root.tokens.labelSize
              font.weight: cell.focused ? Font.Bold : Font.Normal
              renderType: Text.NativeRendering
            }
          }

            } }
          }

          Loader {
            anchors.fill: parent
            active: root.renderStyle === "magic"
            sourceComponent: Component { Item {
              anchors.fill: parent
          Presentation.IconText {
            barText: true
            wholeInk: true
            visible: root.renderStyle === "magic"
            anchors.centerIn: parent
            anchors.verticalCenterOffset: cell.focused ? 0 : 1
            text: cell.focused ? "✦" : cell.occupied ? "✧" : "·"
            color: cell.tintColor(cell.magicColor)
            font.family: "Adwaita Mono"
            font.pixelSize: Commons.Style.space(cell.focused ? 22 : 18)
            renderType: Text.NativeRendering
          }

            } }
          }

          Loader {
            anchors.fill: parent
            active: root.renderStyle === "kanji"
            sourceComponent: Component { Item {
              anchors.fill: parent
          Presentation.IconText {
            barText: true
            wholeInk: true
            hintedInk: true
            visible: root.renderStyle === "kanji"
            anchors.centerIn: parent
            text: root.workspaceLabel(cell.modelData) >= 1 && root.workspaceLabel(cell.modelData) <= 10
              ? ["一", "二", "三", "四", "五",
                 "六", "七", "八", "九", "十"][root.workspaceLabel(cell.modelData) - 1]
              : String(cell.modelData)
            color: cell.tintColor(cell.kanjiColor)
            font.family: "Noto Sans CJK JP"
            font.pixelSize: Commons.Style.space(cell.focused ? 15 : 13)
            font.weight: Font.Normal
            renderType: Text.NativeRendering
          }

            } }
          }

          Loader {
            anchors.fill: parent
            active: root.renderStyle === "rings"
            sourceComponent: Component { Item {
              anchors.fill: parent
          Presentation.IconText {
            barText: true
            visible: root.renderStyle === "rings"
            anchors.centerIn: parent
            anchors.alignWhenCentered: !root.tightRings
            text: root.workspaceLabel(cell.modelData)
            color: cell.tintColor(root.widgetInk)
            opacity: cell.ringOpacity + (1 - cell.ringOpacity) * cell.hoverPhase
            font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
            font.pixelSize: Commons.Style.space(12)
            font.weight: Font.Normal
            font.hintingPreference: Font.PreferNoHinting
            renderType: Text.QtRendering
          }

            } }
          }

          Loader {
            anchors.fill: parent
            active: root.renderStyle === "aurora"
            sourceComponent: Component { Item {
              anchors.fill: parent
          Item {
            visible: root.renderStyle === "aurora"
            anchors.centerIn: parent
            width: cell.auroraWidth
            height: Commons.Style.space(16)

            Rectangle {
              id: auroraMarker
              transform: Translate {
                x: surfaceInk.enabled ? root.markerShiftX(cell,
                  auroraMarker.parent.x + auroraMarker.x) : 0
                y: surfaceInk.enabled ? root.markerShiftY(
                  auroraMarker.parent.y + auroraMarker.y, auroraMarker.height) : 0
              }
              anchors.verticalCenter: parent.verticalCenter
              x: surfaceInk.rasterExtent((parent.width - width) / 2)
              width: surfaceInk.rasterExtent(cell.auroraMarkerWidth)
              height: cell.auroraMarkerHeight
              radius: height / 2
              color: cell.tintColor(root.widgetInk)
              opacity: cell.auroraOpacity + (1 - cell.auroraOpacity) * cell.hoverPhase
              antialiasing: true
            }
          }

            } }
          }

          Loader {
            anchors.fill: parent
            active: root.renderStyle === "pacman" && root.paintReady
            sourceComponent: Component { Item {
              anchors.fill: parent
          Presentation.PacmanWorkspaceMarker {
            animateInk: root.bar?.foregroundAnimationEnabled !== false
            visible: root.renderStyle === "pacman"
            anchors.centerIn: parent
            focused: cell.focused && !(root.pacmanTraveling
              && cell.modelData === root.pacmanTargetWorkspaceId)
            occupied: cell.occupied
            hovered: cellPointer.containsMouse
            eatProgress: root.pacmanTraveling
                && cell.modelData === root.pacmanTargetWorkspaceId
              ? root.pacmanEatProgress : 0
            eatDirection: root.pacmanTravelDirection
            activeColor: root.pacmanActiveColor
            occupiedColor: root.tokens.clear && cell.workspaceInfo.urgent ? root.tokens.clearWarning : root.pacmanOccupiedColor
            emptyColor: root.pacmanEmptyColor
            hoverColor: root.pacmanHoverColor
          }

            } }
          }

          Presentation.BarMouseArea {
            bar: root.bar
            id: cellPointer
            anchors.fill: parent
            anchors.leftMargin: root.tightRings ? Math.min(0, parent.width - 21) / 2 : 0
            anchors.rightMargin: anchors.leftMargin
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: {
              if (root.bar) root.bar.showTooltip(
                workspaceSurface, root.workspaceTooltip(cell.modelData))
            }
            onExited: {
              if (root.bar) root.bar.hideTooltip(workspaceSurface)
            }
            onActivated: function(mouse) {
              if (root.bar) root.bar.hideTooltip(workspaceSurface)
              if (mouse.button === Qt.RightButton) root.toggle()
              else root.activateWorkspace(cell.modelData)
            }
          }
        }
      }
    }

    Item {
      id: pacmanRunner
      visible: root.pacmanTraveling && root.renderStyle === "pacman"
      z: 4
      x: root.pacmanTravelX - width / 2
      y: Math.round((parent.height - height) / 2)
      width: Commons.Style.space(22)
      height: Commons.Style.space(18)

      Loader {
        anchors.fill: parent
        active: root.renderStyle === "pacman"
        sourceComponent: Component { Item {
        id: pacmanRunnerVisual
        anchors.fill: parent
        transform: Scale {
          origin.x: pacmanRunnerVisual.width / 2
          origin.y: pacmanRunnerVisual.height / 2
          xScale: root.pacmanTravelDirection
        }

        Text {
          id: pacmanRunnerGlyph
          anchors.centerIn: parent
          text: "󰮯"
          color: root.pacmanActiveColor
          font.family: "JetBrainsMono Nerd Font"
          font.pixelSize: Commons.Style.space(14)
          font.weight: Font.Bold
          horizontalAlignment: Text.AlignHCenter
          verticalAlignment: Text.AlignVCenter
          renderType: Text.NativeRendering
        }

        Canvas {
          id: pacmanMouthFill
          anchors.centerIn: parent
          width: Commons.Style.space(16)
          height: width
          property real closure: root.pacmanMouthClosure
          property color fillColor: root.pacmanActiveColor

          onClosureChanged: requestPaint()
          onFillColorChanged: requestPaint()
          onPaint: {
            const context = getContext("2d")
            const centerX = width / 2
            const centerY = height / 2
            const radius = Math.min(width, height) * 0.38
            const angle = 0.70 * Math.max(0, Math.min(1, closure))
            context.clearRect(0, 0, width, height)
            if (angle <= 0.001) return
            context.fillStyle = String(fillColor)
            context.beginPath()
            context.moveTo(centerX, centerY)
            context.arc(centerX, centerY, radius,
              -angle, angle, false)
            context.closePath()
            context.fill()
          }
        }
        }
      }
      }
    }
  }

  SequentialAnimation {
    id: pacmanTravel
    running: false

    ParallelAnimation {
      NumberAnimation {
        target: root
        property: "pacmanTravelX"
        from: root.pacmanTravelFromX
        to: root.pacmanTravelTargetX
        duration: root.pacmanTravelDuration
        easing.type: Easing.InOutSine
      }

      SequentialAnimation {
        loops: root.pacmanBiteCount
        NumberAnimation {
          target: root
          property: "pacmanMouthClosure"
          from: 0
          to: root.pacmanMaxMouthClosure
          duration: root.pacmanBiteHalfDuration
          easing.type: Easing.InOutSine
        }
        NumberAnimation {
          target: root
          property: "pacmanMouthClosure"
          from: root.pacmanMaxMouthClosure
          to: 0
          duration: root.pacmanBiteHalfDuration
          easing.type: Easing.InOutSine
        }
      }

      SequentialAnimation {
        PauseAnimation { duration: root.pacmanEatLeadIn }
        NumberAnimation {
          target: root
          property: "pacmanEatProgress"
          from: 0
          to: 1
          duration: root.pacmanEatDuration
          easing.type: Easing.InCubic
        }
      }
    }

    ScriptAction { script: root.finishPacmanTravel() }
  }

  Loader {
    id: signs
    property int invoked: -1
    function lightY() {
      const slot = item?.slots[invoked] ?? item?.focusSlot
      return slot ? item.markY(slot) + slot.len / 2 : height / 2
    }
    active: !!root.light
    width: root.width
    sourceComponent: Presentation.LightCell {
      id: spaces
      m: root.light
      open: root.opened
      onOpenChanged: if (!open) signs.invoked = -1
      readonly property bool numbers: !m.paper && root.workspaceService?.config?.v3LightStyle === 'numbers'
      readonly property bool fixed: !m.paper && !numbers && root.workspaceService?.mode !== 'active'
      // Animate only occupancy. Focus travel has its own cursor; opening a
      // window under it must not change either the pitch or the origin.
      // The service may emit the same state through IDs, entries and focus.
      // Only a changed mark should invalidate the animated row.
      readonly property var incoming: root.displayedWorkspaceIds.map(id => root.workspaceState(id))
      property var marks: []
      onIncomingChanged: {
        if (incoming.length !== marks.length || incoming.some((v,i) => {
          const old = marks[i]
          return v.id !== old.id || v.focused !== old.focused
            || v.occupied !== old.occupied || v.urgent !== old.urgent
        })) marks = incoming
      }
      readonly property var slots: {
        let y = 0
        const ready = fixed && targets.count === marks.length
        return marks.map((info,i) => {
          const ink = info.occupied ? m.occupied : 0
          const len = m.paper ? m.trayGap : numbers || info.focused ? m.active
            : ready ? targets.itemAt(i)?.ink ?? ink : ink
          const slot = { id:info.id, i, y, len, info }
          y += len
          return slot
        })
      }
      readonly property var focusSlot: slots[root.focusedDisplayIndex]
      readonly property alias cursor: slider
      readonly property int used: fixed ? 0 : slots.filter(s => s.info.occupied).length
      readonly property int reserve: fixed ? 4 : Math.min(slots.length - 1, Math.max(3, used))
      implicitHeight: m.paper ? slots.length * m.trayGap : numbers ? slots.length * m.active + 12
        : slots.length ? 25 + m.active + reserve * m.occupied + (slots.length - 1) * m.gap : 0
      readonly property real free: {
        if (!fixed || !slots.length) return 0
        const last = slots[slots.length-1]
        return implicitHeight - last.y - last.len
      }
      // Follow a moving target directly instead of restarting the focus
      // animation on every frame of a background window opening/closing.
      readonly property bool redistributing: fixed && slots.some(s => !s.info.focused
        && s.len !== (s.info.occupied ? m.occupied : 0))
      readonly property real gap: numbers ? 0 : !fixed ? m.gap
        : Math.min(m.gap, (free-25)/Math.max(1,slots.length-1))
      readonly property real above: m.paper ? 0 : numbers ? 6 : fixed ? (free-(slots.length-1)*gap)/2
        : Math.round((implicitHeight - m.active - (used - .5) * m.occupied - (slots.length - 1) * gap) / 2)
      function markY(slot) { return above + slot.y + slot.i*gap }
      Repeater {
        id: targets
        model: spaces.marks.length
        delegate: Item {
          id: target
          required property int index
          property real ink: spaces.fixed && spaces.marks[index]?.occupied ? spaces.m.occupied : 0
          Behavior on ink { enabled: spaces.fixed; NumberAnimation { duration: Commons.Style.duration(150); easing.type: Easing.OutCubic } }
          readonly property var slot: spaces.slots[index] ?? {i:index, y:0, len:0, info:{}}
          property alias numeral: label.numeral
          function lightY() { return pad + slot.len / 2 }
          function lightTag() { return [0xF0570, ...root.workspaceTooltip(slot.id).split(' · ')] }
          readonly property real pad: index ? spaces.gap / 2 : spaces.above
          property real over: !spaces.m.paper && !spaces.numbers && mouse.containsMouse && !slot.info.focused ? 1 : 0
          Behavior on over { NumberAnimation { duration: Commons.Style.duration(150) } }
          width: spaces.width
          y: spaces.markY(slot) - pad
          height: index + 1 === spaces.slots.length ? spaces.height - y : pad + slot.len + spaces.gap / 2
          Loader {
            id: label
            x: (target.width - width) / 2
            y: (target.height - height) / 2
            sourceComponent: spaces.m.paper || spaces.numbers ? numeral : target.stroke
            readonly property Component numeral: Presentation.LightText {
              width: target.width; height: target.height
              readonly property int n: target.slot.id === undefined ? 0 : root.workspaceLabel(target.slot.id)
              readonly property bool selected: target.slot.info.focused || mouse.containsMouse || signs.invoked === target.index
              readonly property bool kanji: spaces.m.paper && root.workspaceService?.config?.v3Style === 'kanji'
              readonly property var ink: spaces.m.palette
              text: kanji && n >= 1 && n <= 10 ? '一二三四五六七八九十'[n-1] : String(n)
              printed: spaces.m.paper
              centerY: spaces.numbers ? target.lightY() : target.height / 2 - (raised ? .5 : 0)
              pixels: spaces.numbers ? spaces.m.digits : 15.5 * spaces.m.zoom; limit: 19
              font.family: kanji ? 'Noto Sans CJK JP' : root.bar.fontFamily
              font.weight: selected || target.slot.info.occupied ? Font.Bold : Font.Normal
              color: parent !== label ? (ink.dark ? ink.paper : ink.plate)
                : selected && !target.slot.info.focused && spaces.dye ? spaces.dye.textHot
                : selected ? (spaces.numbers ? Qt.tint(ink.accent, ink.hot) : ink.accent)
                : target.slot.info.urgent ? ink.warning
                : target.slot.info.occupied ? spaces.dye?.text ?? (spaces.numbers ? ink.ink : ink.signInk)
                : spaces.dye?.empty ?? (spaces.numbers ? ink.dim : ink.track)
            }
          }
          readonly property Component stroke: Presentation.LightStroke {
            cell: spaces
            dy: target.lightY() - target.height / 2
            line: Qt.vector4d(0, -target.slot.len / 2, 0, target.slot.len / 2)
            pen: m.dot + m.grow * target.over
            warning: !!target.slot.info.urgent
            glow: 'transparent'; halo: 'transparent'; body: 'transparent'
            core: warning ? palette.warningCore : dye && !target.slot.info.focused ? dye.text : palette.core
            hot: dye?.textHot ?? palette.hot
            track: !target.slot.len
            rail: track ? dye?.empty ?? palette.dim : 'transparent'
            lit: target.slot.len || warning ? 1 : target.over * 0.8
            heat: target.over * (track ? 0.7 : 0.55)
          }
          Presentation.BarMouseArea {
            id: mouse
            anchors.fill: parent
            bar: root.bar
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onEntered: root.bar.showTooltip(target, root.workspaceTooltip(target.slot.id))
            onExited: root.bar.hideTooltip(target)
            onActivated: event => {
              if (event.button !== Qt.RightButton) return root.activateWorkspace(target.slot.id)
              signs.invoked = target.index
              root.toggle()
            }
            onWheel: event => root.scrollWorkspaces(event.angleDelta.y)
          }
        }
      }
      Rectangle {
        id: stamp
        visible: spaces.m.paper && !!spaces.focusSlot
        width: 22 * spaces.m.zoom; height: width; radius: 3; color: root.tokens.accent
        readonly property real pitch: spaces.m.trayGap
        x: (parent.width - width) / 2; y: (spaces.focusSlot?.y ?? 0) + (pitch - height) / 2
        Behavior on y { enabled: stamp.visible; NumberAnimation { duration: Commons.Style.duration(210); easing.type: Easing.OutCubic } }
        // Clip the contrasting ink to the moving stamp, even between two slots.
        clip: true
        Repeater {
          model: stamp.visible ? 2 : 0
          delegate: Loader {
            required property int index
            readonly property int row: Math.floor(stamp.y / stamp.pitch) + index
            sourceComponent: y < stamp.height && row < targets.count ? targets.itemAt(row)?.numeral ?? null : null
            width: stamp.width; height: stamp.pitch; y: row * height - stamp.y
          }
        }
      }
      Presentation.LightStroke {
        id: slider
        cell: spaces; dye: null
        visible: !spaces.m.paper && !!spaces.focusSlot
        property real first: firstTarget
        property real last: firstTarget + m.active
        readonly property real firstTarget: spaces.focusSlot && !m.paper ? spaces.markY(spaces.focusSlot) : 0
        Behavior on first { id: up; enabled: !spaces.redistributing; NumberAnimation { duration: Commons.Style.duration(up.targetValue < slider.first ? 130 : 240); easing.type: Easing.OutCubic } }
        Behavior on last { id: down; enabled: !spaces.redistributing; NumberAnimation { duration: Commons.Style.duration(down.targetValue > slider.last ? 130 : 240); easing.type: Easing.OutCubic } }
        dy: (first + last - parent.height) / 2
        z: spaces.numbers ? -1 : 0
        lit: spaces.numbers ? .6 : 1
        line: spaces.numbers ? Qt.vector4d(0, -2.5, 0, 2.5) : Qt.vector4d(0, (first-last)/2, 0, (last-first)/2)
        pen: spaces.numbers ? 7 : m.dot
        body: spaces.numbers ? 'transparent' : palette.body
        core: spaces.numbers ? 'transparent' : palette.core
        glow: spaces.numbers ? palette.halo : palette.glow
        heat: !spaces.numbers && (!m.hot || m.hot === spaces) ? 1 : 0
      }
    }
  }
  Loader { id: panelLoader }
}
