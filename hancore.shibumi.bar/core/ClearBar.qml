pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Io
import qs.Commons as Commons
import "../styles/shibumi" as Horizontal
import "../styles/light" as Light

// One sampler per host. Only signs use this palette; the facade, panel and
// tooltip colors keep coming from the original style, even during inversion.
Loader {
  id: root
  required property var bar
  property string answer
  readonly property bool mist: answer === 'mist'
  readonly property bool inverted: answer === String(Commons.Color.background).toLowerCase()
  sourceComponent: !bar.visualTokens?.clearRequested ? null : bar.visualTokens.family === 'v3' ? side : horizontal
  Component { id: side; Light.VisualTokens { bar: root.bar; clear: true; inverted: root.inverted } }
  Component { id: horizontal; Horizontal.VisualTokens { bar: root.bar; clear: true; inverted: root.inverted } }

  property int wallpaper: 0
  FileView {
    path: root.bar.home + '/.local/state/omarchy/current/theme'
    printErrors: false
    watchChanges: root.active
    onFileChanged: root.wallpaper++
  }
  readonly property string edge: bar.clearEdge || bar.position
  readonly property int size: !bar.clearEdge || !bar.targetStyle || bar.visualTokens?.clearRequested ? bar.barSize
    : bar.targetStyle === 'light' ? 32
    : Commons.Style.space(bar.targetStyle === 'full' ? 28 : bar.targetStyle === 'shibumi' ? 35 : 33)
  readonly property var request: active ? [edge, String(size),
    String(Commons.Color.foreground), String(Commons.Color.background), wallpaper] : null
  onRequestChanged: Qt.callLater(sample)

  function sample() {
    if (!request || probe.running || probe.started === request) return
    probe.started = request
    probe.command = ['omarchy-bar-text-color', ...request.slice(0, 4), '--spans', '0-1']
    probe.running = true
  }
  Process {
    id: probe
    property var started
    stdout: StdioCollector { id: reply; waitForEnd: true }
    onExited: code => {
      if (started !== root.request) Qt.callLater(root.sample)
      else root.answer = code ? '' : reply.text.trim().toLowerCase()
    }
  }
}
