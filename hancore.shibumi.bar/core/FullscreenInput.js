.pragma library

// Whether a workspace holds a real fullscreen window (Hyprland fullscreen bit 2),
// which visually hides top-layer bars and must receive edge clicks instead of
// the bar. Maximized windows report fullscreen 1 and keep the bar interactive.
function fullscreenOn(toplevels, workspaceId) {
  if (workspaceId === null || workspaceId === undefined) return false
  var list = toplevels || []
  for (var i = 0; i < list.length; i++) {
    var toplevel = list[i]
    if (!toplevel || !toplevel.workspace || toplevel.workspace.id !== workspaceId)
      continue
    var ipc = toplevel.lastIpcObject
    if (ipc && (Number(ipc.fullscreen) & 2) !== 0) return true
  }
  return false
}
