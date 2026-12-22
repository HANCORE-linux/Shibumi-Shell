import Quickshell.Io

Process {
  id: probe
  required property var tokens
  property bool pending: false
  command: ["hyprctl", "-j", "getoption", "decoration:blur:enabled"]
  running: true
  stdout: StdioCollector { id: reply; waitForEnd: true }
  onExited: (code, status) => {
    if (tokens.blurProbe !== probe) return
    let option
    try { option = JSON.parse(reply.text) } catch (_) {}
    tokens.blurProbe = null
    if (pending) tokens.refreshBlur()
    else tokens.blurEnabled = code === 0 && status === 0
      && option?.option === command[3] && option.bool === true
    destroy()
  }
}
