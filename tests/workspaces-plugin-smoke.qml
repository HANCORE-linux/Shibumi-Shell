import QtQuick
import Quickshell
import "workspaces" as Workspaces

ShellRoot {
  id: root

  property int phase: 0
  property int geometryWaits: 0
  property int admissionWaits: 0
  property int animationWaits: 0
  property real preInterruptX: 0
  property real oldPacmanTargetX: 0

  function auroraMarker(item) {
    for (const child of item.children || []) { if ("radius" in child) return child; const found = auroraMarker(child); if (found) return found }
  }
  function fail(message) {
    console.error("workspace-widget-smoke:", message)
    Qt.exit(1)
    throw new Error(message)
  }

  QtObject {
    id: paletteState
    function paletteColor(id) {
      if (id === "color03") return "#d4a72c"
      if (id === "color06") return "#45a8a0"
      if (id === "color01") return "#d84a5b"
      return "#e8e8e8"
    }
  }

  QtObject {
    id: fakeShell
    function serviceFor(id) {
      if (id === "hancore.shibumi.workspaces") return workspaceState
      if (id === "hancore.shibumi.state") return paletteState
      return null
    }
  }

  QtObject {
    id: preferenceState
    property var config: ({
      workspace: ({ version: 1, mode: "5", style: "numbers" })
    })
    property var requestedConfig: config
    function setWorkspacePreference(name, value) {
      const next = JSON.parse(JSON.stringify(fakeBar.workspaceConfig))
      next[name] = value
      fakeBar.workspaceConfig = next
      requestedConfig = ({ workspace: next })
      return true
    }
  }

  QtObject {
    id: commandRecorder
    function run(command) {
      fakeBar.lastCommand = command.slice()
      return true
    }
  }

  QtObject {
    id: fakeBar
    property bool vertical: false
    property int barSize: 28
    property string position: "top"
    property string fontFamily: "monospace"
    property color foreground: "#e8e8e8"
    property color barForeground: foreground
    property color background: "#181818"
    property color urgent: "#88bbee"
    property var visualTokens: ({
      shellStyle: "full",
      v2Shell: true,
      pillHeight: 24,
      pillRadius: 12,
      pill: "#332f2f",
      pillBorder: "#555050",
      pillBorderWidth: 1,
      pillShadow: "#000000",
      shadowEnabled: false,
      contentGap: 5,
      labelSize: 12,
      ink: fakeBar.foreground,
      seal: fakeBar.urgent,
      paper: fakeBar.background,
      presentation: ({ radius: "large" }),
      workspacePillPadding: function(style) { return style === "numbers" ? 2 : 4 },
      widgetHasFill: function(settings) {
        return settings && settings.color === "color01"
      },
      widgetFillColor: function(settings) {
        return settings && settings.color === "color01"
          ? paletteState.paletteColor("color01") : "transparent"
      },
      widgetSurfaceOpacity: function(settings) {
        return settings && settings.surfaceOpacity !== undefined
          ? Number(settings.surfaceOpacity) : 1
      },
      widgetContentColor: function(settings, fallback) {
        return settings && settings.color === "color01"
          && settings.tone === "background" ? fakeBar.background : fallback
      }
    })
    property bool foregroundAnimationEnabled: false
    property var activePopout: null
    property var layoutController: ({ v2Mode: true })
    property var workspaceConfig: ({ version: 1, mode: "5", style: "numbers" })
    property var shell: fakeShell
    property var lastCommand: []

    property var clickTargets: []
    function registerClickTarget(target) { if (clickTargets.indexOf(target) < 0) clickTargets = clickTargets.concat([target]) }
    function unregisterClickTarget(target) { clickTargets = clickTargets.filter(item => item !== target) }
    function showTooltip(_target, _text) {}
    function hideTooltip(_target) {}
    function requestPopout(owner) { activePopout = owner }
    function releasePopout(owner) { if (activePopout === owner) activePopout = null }
    function switchPanelFrom(_owner, _direction) { return false }
  }

  Workspaces.WorkspaceActions {
    id: actions
    commandRunner: commandRecorder
  }

  Workspaces.WorkspaceService {
    id: workspaceState
    shell: fakeShell
    manifest: ({id: "hancore.shibumi.workspaces", version: "0.3.4", kinds: ["service"]})
    stateService: preferenceState
    backendOverride: QtObject {
      property var focusedWorkspace: ({ id: 8 })
      property var workspaces: [
        { id: 2, toplevels: { values: [{}] } },
        { id: 8, toplevels: { values: [{}, {}] } },
        { id: -1, toplevels: { values: [{}] } },
        { id: -99, name: 'special:tools' },
        { id: -1337, name: 'Writing room', toplevels: { values: [{}] } },
        { id: 12345, name: '12345' }
      ]
      function focusWorkspace(id) { return actions.focusWorkspace(id) }
    }
  }

  QtObject {
    id: persistFiveState
    property var config: ({
      workspace: ({ version: 1, mode: "5", style: "numbers" })
    })
  }

  Workspaces.WorkspaceService {
    id: occupiedOutsidePersistState
    stateService: persistFiveState
    backendOverride: QtObject {
      property var focusedWorkspace: ({ id: 2 })
      property var workspaces: [
        { id: 2, toplevels: { values: [{}] } },
        { id: 7, toplevels: { values: [{}] } }
      ]
      function focusWorkspace(id) { return actions.focusWorkspace(id) }
    }
  }

  Workspaces.BarWidget {
    id: widget
    bar: fakeBar
    settings: ({})
    panelSource: Qt.resolvedUrl("WorkspaceTestPanel.qml")
  }

  Workspaces.BarWidget {
    id: secondWidget
    bar: fakeBar
    settings: ({})
    panelSource: Qt.resolvedUrl("WorkspaceTestPanel.qml")
  }

  Timer {
    interval: 60
    repeat: true
    running: true
    onTriggered: {
      if (root.phase === 0) {
        if (++root.admissionWaits > 100) return root.fail("service admission timed out")
        if (!workspaceState.backendAdmitted) return
        if (workspaceState.entries.length !== 2
            || workspaceState.visibleWorkspaceIds.join(",") !== "1,2,3,4,5,8"
            || occupiedOutsidePersistState.visibleWorkspaceIds.join(",")
              !== "1,2,3,4,5,7"
            || widget.renderedWorkspaceCount !== 6
            || secondWidget.renderedWorkspaceCount !== 6
            || widget.workspaceService !== secondWidget.workspaceService
            || widget.panelLoaded || secondWidget.panelLoaded)
          return root.fail("initial service/widget contract")
        if (widget.workspacePadding !== 2 || Math.round(widget.implicitWidth) !== 161)
          return root.fail("V1 numbers presentation geometry")
        if (widget.numberMarkerRadius !== 10
            || widget.frameMarkerRadius !== 5)
          return root.fail("V2 fixed marker radius contract")
        const pointer = widget.workspaceCell(8).children.find(item => typeof item.triggerPress === "function")
        if (!pointer || !fakeBar.clickTargets.includes(pointer)) return root.fail("workspace click registration")
        pointer.triggerPress(Qt.LeftButton)
        if (!fakeBar.lastCommand[2].includes('"8"')) return root.fail("forwarded workspace selection")
        pointer.triggerPress(Qt.RightButton)
        if (!widget.opened) return root.fail("forwarded workspace panel")
        widget.close(); fakeBar.lastCommand = []
        widget.enabled = false; pointer.triggerPress(Qt.LeftButton); widget.enabled = true
        if (fakeBar.lastCommand.length) return root.fail("disabled workspace took a click")
        for (const [focus, delta, target, mode] of [[8, -120, 0], [8, 60, 0], [8, 60, 5],
                                                   [5, -120, 8, "icon"], [1, 120, 0], [1, -120, 2]]) {
          widget.settings = mode ? { displayMode: mode } : {}
          workspaceState.backendOverride.focusedWorkspace = { id: focus }
          fakeBar.lastCommand = []
          widget.scrollWorkspaces(delta)
          if (target ? !fakeBar.lastCommand[2]?.includes('"' + target + '"') : fakeBar.lastCommand.length)
            return root.fail("workspace wheel from " + focus + " by " + delta)
        }
        workspaceState.backendOverride.focusedWorkspace = { id: 8 }
        if (!widget.activateWorkspace(8)
            || fakeBar.lastCommand.join("|")
              !== "hyprctl|dispatch|hl.dsp.focus({ workspace = \"8\" })")
          return root.fail("validated workspace dispatch")
        if (widget.workspaceTooltip(8)
            !== "Workspace 8 · 2 windows · Right-click for workspace panel")
          return root.fail("workspace tooltip contract")
        const extra = workspaceState.sideWorkspaces('')
        if (extra[-1337]?.name !== 'Writing room' || extra[-1337].windowCount !== 1
            || !extra[12345] || extra[-99] || extra[-1] || workspaceState.sideWorkspaces('', -99))
          return root.fail('Light workspace identities')
        if (!actions.focusWorkspace(9999)
            || fakeBar.lastCommand.join("|")
              !== "hyprctl|dispatch|hl.dsp.focus({ workspace = \"9999\" })")
          return root.fail("workspace dispatch upper bound")
        fakeBar.lastCommand = []
        if (actions.focusWorkspace(-1) || actions.focusWorkspace(1.5)
            || actions.focusWorkspace(10000)
            || actions.focusWorkspace("1; reboot")
            || fakeBar.lastCommand.length !== 0)
          return root.fail("invalid workspace dispatch was not rejected")
        actions.commandRunner = ({})
        if (actions.focusWorkspace(2) !== false)
          return root.fail("incomplete command fake fell through to native action")
        actions.commandRunner = commandRecorder
        if (!workspaceState.setPreference("style", "magic")
            || !workspaceState.setPreference("mode", "active")
            || fakeBar.workspaceConfig.style !== "magic"
            || fakeBar.workspaceConfig.mode !== "active"
            || preferenceState.requestedConfig.workspace.style !== "magic"
            || preferenceState.config.workspace.style !== "numbers"
            || workspaceState.setPreference("mode", "unsafe"))
          return root.fail("workspace preference persistence")
        widget.open()
      } else if (root.phase === 1) {
        if (widget.workspaceStyle !== "magic"
            || workspaceState.visibleWorkspaceIds.join(",") !== "2,8"
            || widget.renderedWorkspaceCount !== 2)
          return root.fail("reactive workspace presentation")
        if (widget.workspacePadding !== 4 || Math.round(widget.implicitWidth) !== 51) {
          root.geometryWaits++
          if (root.geometryWaits < 10) return
          return root.fail("V1 magic presentation geometry: " + widget.implicitWidth)
        }
        root.geometryWaits = 0
        if (!widget.opened || !widget.panelLoaded || !widget.panelLoaderReady)
          return root.fail("lazy workspace panel open")
        if (secondWidget.opened || secondWidget.panelLoaded)
          return root.fail("screen-local workspace panel isolation")
        widget.close()
        if (!workspaceState.setPreference("style", "kanji")
            || workspaceState.setPreference("style", "unsafe"))
          return root.fail("Kanji workspace preference")
      } else if (root.phase === 2) {
        if (widget.workspaceStyle !== "kanji"
            || Math.round(widget.implicitWidth) !== 57) {
          root.geometryWaits++
          if (root.geometryWaits < 10) return
          return root.fail("V2 Kanji presentation geometry: " + widget.implicitWidth)
        }
        root.geometryWaits = 0
        if (!workspaceState.setPreference("style", "rings"))
          return root.fail("Frame workspace preference")
      } else if (root.phase === 3) {
        if (widget.workspaceStyle !== "rings"
            || Math.round(widget.implicitWidth) !== 51) {
          root.geometryWaits++
          if (root.geometryWaits < 10) return
          return root.fail("V2 Frame presentation geometry: " + widget.implicitWidth)
        }
        root.geometryWaits = 0
        if (!workspaceState.setPreference("style", "aurora"))
          return root.fail("Aurora workspace preference")
      } else if (root.phase === 4) {
        if (widget.workspaceStyle !== "aurora"
            || Math.round(widget.implicitWidth) !== 58) {
          root.geometryWaits++
          if (root.geometryWaits < 10) return
          return root.fail("V2 Aurora presentation geometry: " + widget.implicitWidth)
        }
        if (!root.animationWaits) workspaceState.backendOverride.focusedWorkspace = ({ id: 2 })
        if (++root.animationWaits <= 5) return
        const marker = root.auroraMarker(widget.workspaceCell(2))
        if (!marker || marker.x !== Math.round(marker.x) || marker.width !== Math.round(marker.width)) return root.fail("Aurora marker is off the DPR-1 grid after 300 ms")
        root.animationWaits = 0; workspaceState.backendOverride.focusedWorkspace = ({ id: 8 })
        root.geometryWaits = 0
        if (!workspaceState.setPreference("style", "pacman"))
          return root.fail("Pacman workspace preference")
      } else if (root.phase === 5) {
        if (widget.workspaceStyle !== "pacman"
            || widget.renderStyle !== "pacman"
            || Math.round(widget.implicitWidth) !== 54
            || String(widget.pacmanActiveColor).toLowerCase() !== "#d4a72c"
            || String(widget.pacmanOccupiedColor).toLowerCase() !== "#88bbee"
            || String(widget.pacmanEmptyColor).toLowerCase() !== "#88bbee"
            || String(widget.pacmanHoverColor).toLowerCase() !== "#88bbee") {
          root.geometryWaits++
          if (root.geometryWaits < 10) return
          return root.fail("V2 Pacman presentation geometry: " + widget.implicitWidth)
        }
        root.geometryWaits = 0
        workspaceState.backendOverride.focusedWorkspace = ({ id: 2 })
      } else if (root.phase === 6) {
        if (!widget.pacmanTraveling
            || widget.pacmanTargetWorkspaceId !== 2
            || widget.pacmanTravelDirection !== -1
            || widget.pacmanTravelSteps !== 1
            || widget.pacmanTravelDuration !== 420
            || widget.pacmanEatDuration !== 240
            || widget.pacmanBiteCount !== 3)
          return root.fail("Pacman eat animation did not start")
      } else if (root.phase === 7) {
        if (widget.pacmanTraveling) {
          root.animationWaits++
          if (root.animationWaits < 12) return
          return root.fail("Pacman eat animation did not finish")
        }
        if (widget.pacmanTargetWorkspaceId !== -1
            || widget.pacmanMouthClosure !== 0
            || widget.pacmanEatProgress !== 0)
          return root.fail("Pacman animation retained completed state")
        root.animationWaits = 0
        const v1Tokens = Object.assign({}, fakeBar.visualTokens)
        v1Tokens.shellStyle = "shibumi"
        v1Tokens.v2Shell = false
        fakeBar.visualTokens = v1Tokens
        widget.settings = ({
          color: "color01",
          colorMode: "border",
          tone: "background",
          surfaceOpacity: 0.6
        })
        fakeBar.layoutController = ({ v2Mode: false })
      } else if (root.phase === 8) {
        if (widget.workspaceStyle !== "pacman"
            || widget.renderStyle !== "pacman"
            || !widget.v1CustomToneActive
            || !Qt.colorEqual(widget.pacmanActiveColor, fakeBar.background)
            || !Qt.colorEqual(widget.pacmanOccupiedColor, fakeBar.background)
            || Math.round(widget.implicitWidth) !== 54) {
          root.geometryWaits++
          if (root.geometryWaits < 10) return
          return root.fail("V1 Pacman presentation geometry: "
            + widget.implicitWidth)
        }
        root.geometryWaits = 0
        workspaceState.backendOverride.focusedWorkspace = ({ id: 8 })
      } else if (root.phase === 9) {
        if (!widget.pacmanTraveling
            || widget.pacmanTargetWorkspaceId !== 8
            || widget.pacmanTravelDirection !== 1)
          return root.fail("V1 Pacman animation did not start: "
            + JSON.stringify({
              focused: widget.focusedWorkspaceId,
              lastFocused: widget.pacmanLastFocusedWorkspaceId,
              sourceX: widget.pacmanCenterX(2),
              targetX: widget.pacmanCenterX(8),
              displayed: widget.displayedWorkspaceIds,
              target: widget.pacmanTargetWorkspaceId,
              direction: widget.pacmanTravelDirection
            }))
        root.preInterruptX = widget.pacmanTravelX
        root.oldPacmanTargetX = widget.pacmanTravelTargetX
        workspaceState.backendOverride.focusedWorkspace = ({ id: 2 })
      } else if (root.phase === 10) {
        if (!widget.pacmanTraveling
            || widget.pacmanTargetWorkspaceId !== 2
            || widget.pacmanTravelDirection !== -1
            || Math.abs(widget.pacmanTravelFromX - root.preInterruptX) > 2
            || Math.abs(widget.pacmanTravelFromX - root.oldPacmanTargetX) < 2)
          return root.fail("interrupted Pacman animation jumped to its old target")
        const smallTokens = Object.assign({}, fakeBar.visualTokens)
        smallTokens.presentation = ({ radius: "small" })
        smallTokens.pillRadius = 6
        fakeBar.visualTokens = smallTokens
        if (!workspaceState.setPreference("style", "rings"))
          return root.fail("V1 Frame workspace preference")
      } else if (root.phase === 11) {
        if (widget.renderStyle !== "rings"
            || widget.pacmanTraveling
            || widget.numberMarkerRadius !== 5
            || widget.frameMarkerRadius !== 3)
          return root.fail("V1 Radius 6 marker contract")
        const motion = widget.frameTarget.parent.parent.children.find(c => c.gridX !== undefined)
        const ring = motion.children[0].item
        if (ring.radius !== 3 || ring.border.width !== 1)
          return root.fail("V1 small ring must paint a rounded square")
        const largeTokens = Object.assign({}, fakeBar.visualTokens)
        largeTokens.presentation = ({ radius: "large" })
        largeTokens.pillRadius = 12
        fakeBar.visualTokens = largeTokens
      } else if (root.phase === 12) {
        if (widget.renderStyle !== "rings"
            || widget.numberMarkerRadius !== 10
            || widget.frameMarkerRadius !== 9)
          return root.fail("V1 Radius 12 marker contract")
        const motion = widget.frameTarget.parent.parent.children.find(c => c.gridX !== undefined)
        const ring = motion.children[0].item
        if (ring.radius !== ring.width / 2 || ring.border.width !== 1)
          return root.fail("V1 large ring must paint a circle")
        widget.settings = ({})
        if (!workspaceState.setPreference("style", "default")
            || !workspaceState.setPreference("mode", "10"))
          return root.fail("workspace presentation reset")
      } else {
        if (widget.opened || widget.panelLoaded
            || secondWidget.opened || secondWidget.panelLoaded
            || widget.workspaceStyle !== "default"
            || workspaceState.visibleWorkspaceIds.length !== 10
            || widget.renderedWorkspaceCount !== 10)
          return root.fail("lazy workspace panel close")
        if (widget.workspacePadding !== 4 || Math.round(widget.implicitWidth) !== 229) {
          root.geometryWaits++
          if (root.geometryWaits < 10) return
          return root.fail("V1 default presentation geometry: " + widget.implicitWidth)
        }
        stop()
        const lazy = Qt.createComponent("workspace-lazy-paint.qml").createObject(root, {workspace: widget})
        if (!lazy || !lazy.check()) return root.fail("lazy paint helper")
        lazy.destroy()
        widget.settings = ({displayMode: "icon-only"})
        if (widget.renderStyle !== "default" || widget.renderedWorkspaceCount !== 10
            || !widget.activateWorkspace(8) || !fakeBar.lastCommand[2].includes('"8"'))
          return root.fail("Icon-only keeps selectable marker row")
        const helper = Qt.createComponent("hancore.shibumi.state/lib/presentation/BarMouseArea.qml").createObject(widget, {bar: fakeBar, acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton})
        let buttons = 0; helper.activated.connect(mouse => buttons |= mouse.button)
        helper.visible = false; helper.triggerPress(Qt.LeftButton); helper.visible = true
        if (buttons) return root.fail("hidden hit target took a click")
        for (const button of [Qt.LeftButton, Qt.RightButton, Qt.MiddleButton]) helper.triggerPress(button)
        if (buttons !== 7) return root.fail("forwarded button coverage")
        helper.bar = null
        if (fakeBar.clickTargets.includes(helper)) return root.fail("old bar retained hit target")
        helper.bar = fakeBar; const count = fakeBar.clickTargets.length; helper.destroy()
        Qt.callLater(function() {
          if (fakeBar.clickTargets.length !== count - 1) return root.fail("destroyed hit target retained")
          const palette = {accent:'white',hot:'white',glow:'white',body:'white',core:'white',halo:'white',dim:'grey',blur:1,bloom:1}
          const light = {palette, paper:false, gap:9, active:22, occupied:7, dot:3, grow:1, zoom:1, trayGap:28, fits:()=>true}
          workspaceState.backendOverride.focusedWorkspace = {id:1}
          workspaceState.backendOverride.workspaces = []
          fakeBar.visualTokens = Object.assign({},fakeBar.visualTokens,{accent:'white', lightFor:()=>light})
          for (const n of [10,5]) {
            workspaceState.setPreference('mode', String(n))
            const height = widget.implicitHeight
            for (let k=1; k<=n; ++k) {
              workspaceState.backendOverride.workspaces = Array.from({length:k},(_,i)=>({id:i+1,toplevels:{values:[{}]}}))
              if (height < 100 || height !== widget.implicitHeight) return root.fail('Light grew at '+k+'/'+n)
            }
            workspaceState.backendOverride.workspaces = []
          }
          console.log("workspaces plugin smoke passed"); Qt.quit()
        })
      }
      root.phase++
    }
  }
}
