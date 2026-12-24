pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "FullscreenInput.js" as FullscreenInput

PanelWindow {
  id: barWindow

  required property var bar
  property bool presented: false
  Connections {
    target: !barWindow.presented && barWindow.visible ? barSurfaceLoader.Window.window : null
    function onFrameSwapped() { barWindow.presented = true }
  }
  readonly property bool validScreen: screen !== null
    && screen.name !== ""
    && screen.width > 0
    && screen.height > 0
  // Allow blur + offset (V1: 8 + 1, V2: 9 + 2) outside layout and input.
  // Keep the existing top fringe. Bottom glass needs window-local blur rows at y=0.
  readonly property int shadowPadding: {
    const tokens = bar.visualTokens
    if (bar.vertical || !tokens) return 0
    const bottom = bar.position === "bottom"
    if (tokens.shellStyle === "notch") return bottom ? 0 : 1
    if (!tokens.v2Shell) return tokens.shadowEnabled && !(bottom && tokens.glass) ? 9 : 0
    if (!bottom && tokens.shellStyle !== "dock") return 11
    return tokens.v2ShadowEnabled && !tokens.glass ? 11 : 0
  }
  readonly property var layoutSession: dragSession
  readonly property real surfaceWidth: barSurfaceLoader.item
    ? Number(barSurfaceLoader.item.width) || 0 : 0
  readonly property int responsiveStage: barSurfaceLoader.item
    && "responsiveStage" in barSurfaceLoader.item
      ? Number(barSurfaceLoader.item.responsiveStage) || 0 : 0
  readonly property var responsiveProbe: barSurfaceLoader.item
    && "responsiveProbe" in barSurfaceLoader.item
      ? barSurfaceLoader.item.responsiveProbe : ({})

  visible: bar.hostReady && bar.styleReady && validScreen && !bar.barHidden
    && windowRecovery.recoveryVisible
  // Hyprland 0.56+ passes pointer input through a faded top-layer bar only
  // while it keeps the layer below fullscreen; switching workspaces, Alt+Tab,
  // another window leaving fullscreen, or a layer remap can lift the invisible
  // bar back above fullscreen for hit-testing. Clear the input mask under a
  // real fullscreen window so the hidden bar never steals edge clicks.
  readonly property bool underFullscreen: {
    if (!validScreen) return false
    var monitor = Hyprland.monitorFor(screen)
    var workspace = monitor ? monitor.activeWorkspace : null
    var ipc = monitor ? monitor.lastIpcObject : null
    var special = ipc ? ipc.specialWorkspace : null
    return !!workspace && !!ipc && FullscreenInput.fullscreenOn(Hyprland.toplevels.values,
      workspace.id, workspace.hasFullscreen, special ? special.name : null,
      { x: ipc.x, y: ipc.y, width: screen.width, height: screen.height })
  }

  Connections {
    target: barWindow.screen
    function onGeometryChanged() {
      Hyprland.refreshMonitors()
      Hyprland.refreshToplevels()
    }
  }

  // Keep the anchor window edge-local in every presentation and while editing.
  // The reserved desktop area remains the independent exclusiveZone below.
  readonly property int overhang: bar.vertical ? 44 : 0
  implicitWidth: bar.vertical && validScreen ? bar.barSize + overhang : 0
  implicitHeight: !bar.vertical && validScreen ? bar.barSize + shadowPadding : 0
  mask: underFullscreen && !dragSession.editing ? noInputRegion : stripInputRegion
  color: "transparent"
  surfaceFormat.opaque: false

  Region {
    id: stripInputRegion
    item: barSurfaceLoader
  }

  Region {
    id: noInputRegion
  }

  anchors {
    top: bar.position === "top" || bar.vertical
    bottom: bar.position === "bottom" || bar.vertical
    left: bar.position === "left" || !bar.vertical
    right: bar.position === "right" || !bar.vertical
  }

  WlrLayershell.namespace: "shibumi-bar"
  WlrLayershell.layer: WlrLayer.Top
  exclusiveZone: bar.barExclusiveSize
  WlrLayershell.keyboardFocus: dragSession.editing
    ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

  WindowRecovery {
    id: windowRecovery
    targetWindow: barWindow
    targetScreen: barWindow.screen
    recoveryAllowed: barWindow.bar.hostReady
      && barWindow.bar.styleReady
      && !barWindow.bar.barHidden
  }

  DragSession {
    id: dragSession
    layoutController: barWindow.bar.layoutController
    screenName: barWindow.screen ? String(barWindow.screen.name || "") : ""
    originX: barWindow.bar.vertical && barWindow.bar.position === "right"
      && barWindow.validScreen
        ? Math.max(0, barWindow.screen.width - barWindow.width) : 0
    originY: !barWindow.bar.vertical && barWindow.bar.position === "bottom"
      && barWindow.validScreen
        ? Math.max(0, barWindow.screen.height - barWindow.height) : 0
    geometryKey: JSON.stringify([
      barWindow.screen ? String(barWindow.screen.name || "") : "",
      barWindow.screen ? Number(barWindow.screen.width) || 0 : 0,
      barWindow.screen ? Number(barWindow.screen.height) || 0 : 0,
      barWindow.screen ? Number(barWindow.screen.devicePixelRatio) || 1 : 1,
      String(barWindow.bar.position || ""),
      Number(barWindow.bar.barSize) || 0
    ])
  }

  // Unregister the cells while their drag session still has a live context.
  function retireSurface() { barSurfaceLoader.active = false }

  Component.onCompleted: bar.registerLayoutSession(dragSession)
  Component.onDestruction: {
    if (typeof bar.releasePopoutsForScreen === "function")
      bar.releasePopoutsForScreen(dragSession.screenName)
    bar.unregisterLayoutSession(dragSession)
  }

  DragGhostPanel {
    bar: barWindow.bar
    layoutSession: dragSession
    targetScreen: barWindow.screen
  }

  HostedPanelConnector {
    bar: barWindow.bar
    targetScreen: barWindow.screen
  }

  Loader {
    id: editBackdropLoader

    active: dragSession.editing
      && barWindow.visible && barWindow.backingWindowVisible
      && barWindow.bar.hostReady && barWindow.bar.styleReady
      && barWindow.validScreen && !barWindow.bar.barHidden
      && windowRecovery.recoveryVisible
    sourceComponent: Component {
      EditBackdropPanel {
        bar: barWindow.bar
        layoutSession: dragSession
        targetScreen: barWindow.screen
        barVisible: barWindow.visible && barWindow.backingWindowVisible
          && windowRecovery.recoveryVisible
      }
    }
  }

  Rectangle {
    anchors.fill: barSurfaceLoader
    visible: dragSession.editing
    color: "#000000"
    opacity: 0.34
    z: 1
  }

  Loader {
    id: barSurfaceLoader

    x: barWindow.bar.position === "right" ? barWindow.overhang : 0
    width: barWindow.bar.vertical ? barWindow.bar.barSize : parent.width
    height: barWindow.bar.vertical ? parent.height : barWindow.bar.barSize
    y: barWindow.bar.position === "bottom" ? parent.height - height : 0
    active: barWindow.bar.hostReady && barWindow.bar.styleReady
      && barWindow.validScreen && barWindow.bar.visualTokens !== null
    sourceComponent: active ? barWindow.bar.activeStyle.barSurfaceComponent : null
    z: 10
    onLoaded: {
      if (item?.lightSurface) sideOverlay.createObject(item, { surface: item.lightSurface })
      if (item && "layoutSession" in item) item.layoutSession = dragSession
      if (item && "screenName" in item)
        item.screenName = barWindow.screen ? String(barWindow.screen.name || "") : ""
    }
  }

  Component { id: sideOverlay; SideOverlay { bar: barWindow.bar; screen: barWindow.screen } }
  readonly property var lightSurface: bar.vertical ? barSurfaceLoader.item?.lightSurface : null

  PopupWindow {
    id: tooltipWindow

    visible: !barWindow.bar.vertical && barWindow.bar.styleReady
      && barWindow.bar.tooltipShown
      && barWindow.bar.targetBelongsToWindow(barWindow.bar.tooltipTarget, barWindow)
    color: "transparent"
    implicitWidth: tooltipSurfaceLoader.item
      ? Math.ceil(tooltipSurfaceLoader.item.implicitWidth)
      : 0
    implicitHeight: tooltipSurfaceLoader.item
      ? Math.ceil(tooltipSurfaceLoader.item.implicitHeight)
      : 0

    anchor {
      window: barWindow
      adjustment: PopupAdjustment.Slide
      edges: Edges.Top | Edges.Left
      gravity: Edges.Bottom | Edges.Right
      rect.width: 1
      rect.height: 1

      onAnchoring: {
        const target = barWindow.bar.tooltipTarget
        if (!barWindow.bar.targetBelongsToWindow(target, barWindow)) return

        let localX = target.width / 2 - tooltipWindow.implicitWidth / 2
        const gap = barWindow.bar.activeStyle.tooltipGap
        let localY = target.height + gap
        if (barWindow.bar.position === "bottom")
          localY = -tooltipWindow.implicitHeight - gap
        else if (barWindow.bar.vertical) {
          const center = target.mapToItem(barWindow.contentItem, 0, target.height / 2)
          tooltipWindow.anchor.rect.x = barWindow.bar.position === "left"
            ? barSurfaceLoader.width + gap : barSurfaceLoader.x - tooltipWindow.implicitWidth - gap
          tooltipWindow.anchor.rect.y = Math.round(center.y - tooltipWindow.implicitHeight / 2)
          return
        }

        const point = barWindow.contentItem.mapFromItem(target, localX, localY)
        tooltipWindow.anchor.rect.x = Math.round(point.x)
        tooltipWindow.anchor.rect.y = Math.round(point.y)
      }
    }

    Loader {
      id: tooltipSurfaceLoader

      anchors.fill: parent
      active: !barWindow.bar.vertical && barWindow.bar.styleReady
        && barWindow.bar.visualTokens !== null
      sourceComponent: active ? barWindow.bar.activeStyle.tooltipSurfaceComponent : null
    }
  }
}
