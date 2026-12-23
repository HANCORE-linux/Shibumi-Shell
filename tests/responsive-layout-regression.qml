import QtQuick
import "../hancore.shibumi.bar/core/ResponsiveLayout.js" as ResponsiveLayout

Item {
  visible: false

  function fail(message) {
    console.error("responsive-layout-regression:", message)
    Qt.exit(1)
    throw new Error(message)
  }

  function expectVisible(stage, visibleIds, hiddenIds) {
    for (var i = 0; i < visibleIds.length; i++) {
      if (!ResponsiveLayout.groupVisibleAtStage(visibleIds[i], stage))
        return false
    }
    for (var j = 0; j < hiddenIds.length; j++) {
      if (ResponsiveLayout.groupVisibleAtStage(hiddenIds[j], stage))
        return false
    }
    return true
  }

  Component.onCompleted: {
    const order = ["G10", "G9", "G7", "G4", "G5", "G18", "G16", "G17", "G13", "G15", "G3", "G12"]
    const fixed = ["G1", "G2", "G6", "G8", "G11", "G14"]
    const widths = [1000, 850, 650, 500, 450, 410, 390, 350, 300, 240, 190, 160, 120]
    for (let i = 0; i <= order.length; i++) {
      if (!expectVisible(i, fixed.concat(order.slice(i)), order.slice(0, i)))
        return fail("group priority at " + i)
      if (ResponsiveLayout.groupVisibleAtStage("G:custom.widget", i) !== (i < order.length))
        return fail("third-party group must leave with G12")
      if (i === 0 || i === order.length) continue
      const next = ResponsiveLayout.nextNarrowStage
      if (next(i, widths[i] + 24, widths) !== i
          || next(i, widths[i] + 23, widths) !== i + 1
          || next(i + 1, widths[i] + 47, widths) !== i + 1
          || next(i + 1, widths[i] + 48, widths) !== i)
        return fail("stage margins at " + i)
    }
    var stage = ResponsiveLayout.nextNarrowStage(0, 900, widths)
    if (stage !== 1) { fail("normal to compact"); return }
    stage = ResponsiveLayout.nextNarrowStage(stage, 700, widths)
    if (stage !== 2) { fail("compact to portrait"); return }
    stage = ResponsiveLayout.nextNarrowStage(stage, 550, widths)
    if (stage !== 3) { fail("portrait to emergency"); return }
    stage = ResponsiveLayout.nextNarrowStage(stage, 699, widths)
    if (stage !== 2) { fail("emergency hysteresis release"); return }
    stage = ResponsiveLayout.nextNarrowStage(stage, 899, widths)
    if (stage !== 1) { fail("portrait hysteresis release"); return }
    stage = ResponsiveLayout.nextNarrowStage(stage, 1049, widths)
    if (stage !== 0) { fail("compact hysteresis release"); return }
    stage = ResponsiveLayout.nextNarrowStage(0, 1000, widths)
    if (stage !== 0) { fail("exact full-width fit"); return }
    stage = ResponsiveLayout.nextNarrowStage(0, 999, widths)
    if (stage !== 1) { fail("real full-width overflow"); return }
    stage = ResponsiveLayout.nextNarrowStage(stage, 1000, widths)
    if (stage !== 0) { fail("exact full-width recovery"); return }

    const compactCenter = ResponsiveLayout.centerAvailableWidth(
      true, 1920, 5, 4, 300, 400, 12, 100)
    if (compactCenter !== 1178) {
      fail("compact center budget follows the content-driven shell")
      return
    }
    const fullCenter = ResponsiveLayout.centerAvailableWidth(
      false, 1920, 5, 4, 300, 400, 12, 812)
    if (fullCenter !== 812) {
      fail("full center budget ignores measured geometry")
      return
    }

    if (ResponsiveLayout.centerAvailableWidth(
          true, 1920, 5, 4, 300, 400, 12, 100, 160) !== 1018
        || ResponsiveLayout.centerAvailableWidth(
          false, 1920, 5, 4, 300, 400, 12, 812, 160) !== 652
        || ResponsiveLayout.centerAvailableWidth(
          false, 1920, 5, 4, 300, 400, 12, 100, 160) !== 0) {
      fail("center extras were omitted or produced a negative budget")
      return
    }

    console.log("responsive layout regression passed")
    Qt.exit(0)
  }
}
