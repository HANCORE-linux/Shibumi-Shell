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
    if (FullscreenInput.fullscreenOn(null, 1)
        || FullscreenInput.fullscreenOn([], 1)
        || FullscreenInput.fullscreenOn([{ workspace: { id: 1 }, lastIpcObject: { fullscreen: 2 } }], null)
        || FullscreenInput.fullscreenOn([{ workspace: { id: 1 }, lastIpcObject: { fullscreen: 2 } }], undefined)) {
      fail("empty or missing workspace accepted")
      return
    }

    const nonFullscreen = [
      { workspace: { id: 1 }, lastIpcObject: { fullscreen: 0 } },
      { workspace: { id: 1 }, lastIpcObject: { fullscreen: 1 } },
      { workspace: { id: 2 }, lastIpcObject: { fullscreen: 2 } }
    ]
    if (FullscreenInput.fullscreenOn(nonFullscreen, 1)) {
      fail("maximized or other-workspace fullscreen misclassified")
      return
    }

    if (!FullscreenInput.fullscreenOn(nonFullscreen, 2)) {
      fail("real fullscreen (bit 2) not detected")
      return
    }

    const combinedFlags = [
      null,
      {},
      { workspace: { id: 3 } },
      { workspace: { id: 3 }, lastIpcObject: { fullscreen: "invalid" } },
      { workspace: { id: 3 }, lastIpcObject: { fullscreen: 3 } }
    ]
    if (!FullscreenInput.fullscreenOn(combinedFlags, 3)) {
      fail("fullscreen+maximized (bit 2|1) or malformed sibling handling failed")
      return
    }

    console.log("fullscreen input regression passed")
    Qt.exit(0)
  }
}
