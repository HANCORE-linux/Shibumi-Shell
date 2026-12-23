.pragma library

// Third-party groups leave with the last built-in group.
var HideOrder = ["G10", "G9", "G7", "G4", "G5", "G18", "G16", "G17", "G13", "G15", "G3", "G12"]
var Stages = HideOrder.map(function(_id, index) { return index }).concat([HideOrder.length])

function lastVisibleStage(groupId) {
  var index = HideOrder.indexOf(groupId)
  if (index >= 0) return index
  return groupId.startsWith("G:") ? HideOrder.length - 1 : HideOrder.length
}

function groupVisibleAtStage(groupId, stage) {
  return lastVisibleStage(groupId) >= Math.min(HideOrder.length, Number(stage) || 0)
}

function nextNarrowStage(currentStage, availableWidth, stageWidths) {
  var stage = Math.max(0, Math.min(HideOrder.length, Number(currentStage) || 0))
  var width = Math.max(0, Number(availableWidth) || 0)
  if (width <= 0 || !Array.isArray(stageWidths)) return stage
  // An exact full fit wins even when the first groups have zero width.
  if (stageWidths[0] <= width) return 0
  if (stage === 0) stage = 1
  while (stage < HideOrder.length && stageWidths[stage] + 24 > width) stage++
  while (stage > 1 && stageWidths[stage - 1] + 48 <= width) stage--
  return stage
}

function centerAvailableWidth(compactShell, surfaceWidth, frameInset,
                              contentInset, leftWidth, rightWidth,
                              centerGap, measuredSpan, centerExtrasWidth) {
  var extras = Math.max(0, Number(centerExtrasWidth) || 0)
  if (!compactShell)
    return Math.max(0, (Number(measuredSpan) || 0) - extras)

  // Fit, Dock and Notch are content-driven surfaces. Measuring their center
  // budget from the current shell width makes the responsive center feed back
  // into its own input: the compact stage shrinks the shell, which then keeps
  // weather hidden. Use the monitor-local surface capacity, as V2 does.
  return Math.max(0,
    (Number(surfaceWidth) || 0)
    - 2 * Math.max(0, Number(frameInset) || 0)
    - 2 * Math.max(0, Number(contentInset) || 0)
    - Math.max(0, Number(leftWidth) || 0)
    - Math.max(0, Number(rightWidth) || 0)
    - 2 * Math.max(0, Number(centerGap) || 0)
    - extras)
}
