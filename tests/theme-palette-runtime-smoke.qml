pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import "plugin" as StatePlugin
import qs.Commons as Commons

ShellRoot {
  id: root

  property int polls: 0
  property bool swapStarted: false

  QtObject {
    id: fakeShell
    property string pluginId: "hancore.shibumi.state"
    // Deliberately disagree with canonical file truth; runtime must not revive it.
    property var shellConfig: ({
      version: 1,
      bar: { shibumi: { version: 1, presentation: { accent: "color02" } } }
    })
    function updateEntryInline(id, settings) { root.fail("palette read attempted a write"); return false }
  }

  StatePlugin.Service {
    id: state
    shell: fakeShell
    omarchyPath: Quickshell.env("OMARCHY_PATH")
    manifest: ({id: "hancore.shibumi.state", version: "0.3.0", kinds: ["service"]})
  }

  StatePlugin.ThemePalette { id: themeAccent; config: ({presentation: {accent: "accent"}}) }

  function colorText(value) {
    return String(value || "").toLowerCase()
  }

  function fail(message) {
    console.error("theme-palette-runtime-smoke:", message)
    Qt.exit(1)
    throw new Error(message)
  }

  function paletteMatches(values) {
    return state.ready && state.selectedAccent === "color06"
      && root.colorText(state.color01) === values[0]
      && root.colorText(state.color02) === values[1]
      && root.colorText(state.color03) === values[2]
      && root.colorText(state.color04) === values[3]
      && root.colorText(state.color05) === values[4]
      && root.colorText(state.color06) === values[5]
      && root.colorText(state.color07) === values[6]
      && root.colorText(state.color08) === values[7]
      && root.colorText(state.selectedColor) === values[5]
      && root.colorText(themeAccent.selectedColor) === (root.swapStarted ? "#123456" : values[0])
      && Qt.colorEqual(state.paletteColor("accent"), themeAccent.selectedColor)
  }

  Process {
    id: themeSwap
    command: [Quickshell.env("SHIBUMI_THEME_SWAP_SCRIPT")]
    onExited: function(exitCode) {
      if (exitCode !== 0) root.fail("theme swap fixture exited " + exitCode)
      // Native theme switching pushes Commons.Color through IPC, not a watcher.
      Commons.Color.accent = "#123456"
    }
  }

  Timer {
    interval: 20
    running: true
    repeat: true
    onTriggered: {
      root.polls++

      if (!root.swapStarted) {
        if (!root.paletteMatches([
              "#112233", "#223344", "#334455", "#445566",
              "#556677", "#667788", "#778899", "#8899aa"
            ])) {
          if (root.polls < 100) return
          return root.fail("initial palette did not load")
        }
        root.swapStarted = true
        root.polls = 0
        themeSwap.running = true
        return
      }

      if (root.paletteMatches([
            "#8899aa", "#99aabb", "#aabbcc", "#bbccdd",
            "#ccddee", "#ddeeff", "#eeffcc", "#223344"
          ])) {
        stop()
        Commons.Color.accent = "#789abc"
        if (root.colorText(themeAccent.selectedColor) !== "#789abc"
            || root.colorText(state.paletteColor("accent")) !== "#789abc")
          return root.fail("theme accent binding did not follow native palette")
        const warning = () => root.colorText(themeAccent.warningFor(Qt.rgba(1,1,1,1), Qt.rgba(0,0,0,1)))
        themeAccent.color01 = "#565d60"; themeAccent.brightRed = "#de6145"
        const colored = warning()
        themeAccent.brightRed = "#777777"
        if (colored !== "#de6145" || warning() !== "#565d60")
          return root.fail("only a colored bright red should replace a grey red")
        console.log("theme palette runtime smoke passed")
        Qt.quit()
        return
      }

      if (root.polls >= 100)
        root.fail("palette did not reload after atomic theme-directory swap")
    }
  }
}
