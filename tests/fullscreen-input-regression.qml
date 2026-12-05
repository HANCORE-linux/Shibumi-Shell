import QtQuick
import "../hancore.shibumi.bar/core/FullscreenInput.js" as FullscreenInput

Item {
  id: root
  visible: false
  width: 0
  height: 0

  function fail(message) {
    console.error("fullscreen-input-regression:", message)
    Qt.exit(1)
  }

  Component.onCompleted: {
    const screen = { x: 0, y: 0, width: 1920, height: 1080 }
    if (FullscreenInput.fullscreenOn(null, 1, true, null, screen)
        || FullscreenInput.fullscreenOn([], 1, true, null, screen)
        || FullscreenInput.fullscreenOn([{ workspace: { id: 1 }, lastIpcObject: { fullscreen: 2 } }], null, true, null, screen)
        || FullscreenInput.fullscreenOn([{ workspace: { id: 1 }, lastIpcObject: { fullscreen: 2 } }], undefined, true, null, screen)) {
      fail("empty or missing workspace accepted")
      return
    }

    const nonFullscreen = [
      { workspace: { id: 1 }, lastIpcObject: { fullscreen: 0 } },
      { workspace: { id: 1 }, lastIpcObject: { fullscreen: 1, at: [0, 0], size: [1920, 1080] } },
      { workspace: { id: 2 }, lastIpcObject: { fullscreen: 2, at: [0, 0], size: [1920, 1080] } }
    ]
    if (FullscreenInput.fullscreenOn(nonFullscreen, 1, true, null, screen)) {
      fail("maximized or other-workspace fullscreen misclassified")
      return
    }

    if (!FullscreenInput.fullscreenOn(nonFullscreen, 2, true, null, screen)) {
      fail("real fullscreen (bit 2) not detected")
      return
    }

    const combinedFlags = [
      null,
      {},
      { workspace: { id: 3 } },
      { workspace: { id: 3 }, lastIpcObject: { fullscreen: "invalid" } },
      { workspace: { id: 3 }, lastIpcObject: { fullscreen: 3, at: [0, 0], size: [1920, 1080] } }
    ]
    if (!FullscreenInput.fullscreenOn(combinedFlags, 3, true, null, screen)) {
      fail("fullscreen+maximized (bit 2|1) or malformed sibling handling failed")
      return
    }

    if (FullscreenInput.fullscreenOn(nonFullscreen, 2, true, "special:test", screen)) {
      fail("special workspace exposed bar still loses input")
      return
    }
    if (FullscreenInput.fullscreenOn([{ workspace: { id: 2 }, lastIpcObject: { fullscreen: 2, at: [1920, 0], size: [1920, 1080] } }], 2, true, null, screen)) {
      fail("fullscreen column outside output still takes bar input")
      return
    }

    console.log("fullscreen input regression passed")
    Qt.exit(0)
  }
}
