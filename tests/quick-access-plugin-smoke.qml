pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Commons as Commons
import "barcore" as BarCore
import "quickaccess" as QuickAccess

ShellRoot {
  id: root

  property int phase: -1
  property int ticks: 0
  property int screenLifecycleStep: 0
  property var quickSettings: ({ displayMode: "full" })
  readonly property string fixtureImageDir:
    Quickshell.env("SHIBUMI_QUICK_ACCESS_IMAGE_DIR")

  function fixtureImagePath(name) {
    return fixtureImageDir + "/" + String(name || "")
  }

  function fail(message) {
    console.error("quick-access-plugin-smoke:", message)
    Qt.exit(1)
  }

  function visibleText(owner, value) {
    if (!owner) return null
    if ("text" in owner && String(owner.text) === value && owner.visible)
      return owner
    const children = owner.children || []
    for (let index = 0; index < children.length; index++) {
      const match = visibleText(children[index], value)
      if (match) return match
    }
    return null
  }

  QtObject { id: firstScreen; property string name: "DP-1" }
  QtObject { id: replacementFirstScreen; property string name: "DP-1" }
  QtObject { id: secondScreen; property string name: "HDMI-A-1" }
  QtObject { id: missingScreen; property string name: "missing-output" }

  QtObject {
    id: fakeState
    property bool ready: true
    property int revision: 0
    property bool deferImageWrite: false
    property color selectedColor: "#d46a7f"
    property var config: ({
      picker: {
        style: "default",
        imageStyle: "tanzaku",
        mediaStyle: "default"
      }
    })
    function setPickerStyle(value) {
      const style = String(value || "")
      config = ({ picker: {
        style: style,
        imageStyle: style,
        mediaStyle: style
      } })
      revision++
      return true
    }
    function setImagePickerStyleFor(mode, value) {
      if (deferImageWrite) return true
      const picker = JSON.parse(JSON.stringify(config.picker))
      picker[mode + "Style"] = value
      config = ({ picker: picker })
      revision++
      return true
    }
    function setMediaPickerStyle(value) {
      const style = String(value || "")
      const picker = JSON.parse(JSON.stringify(config.picker))
      picker.style = style; picker.mediaStyle = style
      config = ({ picker: picker })
      revision++
      return true
    }
  }

  QtObject {
    id: scalarBar
    property bool barHidden: false
    property int barSize: 37
    property string fontFamily: "Fixture Sans"
    property string position: "bottom"
  }

  QtObject {
    id: fakeIdle
    property bool stayAwake: false
    property int setCalls: 0
    function setIdleEnabled(enabled) { stayAwake = !enabled; setCalls++ }
  }

  QtObject {
    id: fakeShell
    property var bar: scalarBar
    function firstPartyServiceFor(id) { return id === "omarchy.idle" ? fakeIdle : null }
    function serviceFor(pluginId) {
      if (pluginId === "hancore.shibumi.state") return fakeState
      if (pluginId === "hancore.shibumi.quick-access") return quickAccessService
      return null
    }
  }

  QtObject {
    id: fakePickerController
    property bool opened: false
    property int requestSerial: 0
    property string mode: "wallpaper"
    property string currentSelection: root.fixtureImagePath("source-50.png")
    property int selectedIndex: 0
    property bool videoMode: false
    property var filteredEntries: []
    readonly property var selectedEntry: filteredEntries.length > 0
      ? filteredEntries[Math.max(0, Math.min(selectedIndex,
          filteredEntries.length - 1))] : null
    property string title: "Wallpapers"
    property string emptyText: "No wallpapers found"
    function thumbnailUrl(_entry) { return "" }
    function isThumbnailReady(entry) {
      return entry && entry.thumbnailReady === true
    }
    function activateSelected() { return true }
    function selectIndex(index) { selectedIndex = Number(index); return true }
  }

  QtObject {
    id: imageWindowController
    property bool opened: true
    property int requestSerial: 1
    property int imageSourceRevision: 1
    property int thumbnailRevision: 1
    property string mode: "screenshots"
    property string currentSelection: ""
    property int selectedIndex: 50
    property bool videoMode: false
    property var filteredEntries: {
      const rows = []
      for (let i = 0; i < 100; i++)
        rows.push({ label: "entry-" + i,
          sourcePath: root.fixtureImagePath("source-" + i + ".png"),
          thumbnailPath: root.fixtureImagePath("thumb-" + i + ".png"),
          thumbnailReady: true })
      return rows
    }
    readonly property var selectedEntry: filteredEntries[selectedIndex]
    property string title: "Screenshots"
    property string emptyText: "No screenshots found"
    function thumbnailUrl(_entry) {
      return "data:image/svg+xml,%3Csvg%20xmlns=%22http://www.w3.org/2000/svg%22"
        + "%20width=%221%22%20height=%221%22/%3E"
    }
    function isThumbnailReady(_entry) { return true }
    function shouldLoadImage(_entry, index) {
      return Math.abs(Number(index) - selectedIndex) <= 6
    }
    function activateSelected() { return true }
    function selectIndex(index) { selectedIndex = Number(index); return true }
  }

  Item {
    id: fakeBar
    visible: false
    width: 0
    height: 0
    property bool vertical: false
    property int barSize: 35
    property string position: "top"
    property string fontFamily: "monospace"
    property color foreground: "#eeeeee"
    property color background: "#111111"
    property color urgent: "#dd7788"
    property var shell: fakeShell
    property var activePopout: null
    property int releaseCalls: 0
    property var visualTokens: ({
      slotHeight: 28,
      pillHeight: 24,
      pillRadius: 12,
      pillPaddingX: 9,
      pill: "#332f2f",
      paper: "#111111",
      mutedInk: "#999999",
      pillBorder: "#555050",
      pillBorderWidth: 1,
      pillShadow: "#000000",
      shadowEnabled: false,
      iconSize: 18
    })
    function showTooltip(_target, _text) {}
    function hideTooltip(_target) {}
    function requestPopout(owner) { activePopout = owner }
    function releasePopout(owner) {
      releaseCalls++
      if (activePopout === owner) activePopout = null
    }
    function screenForName(name) {
      return name === firstScreen.name ? firstScreen
        : name === secondScreen.name ? secondScreen : null
    }
  }

  Item {
    id: missingPopoutBar
    visible: false
    property bool vertical: false
    property int barSize: 35
    property string position: "top"
    property string fontFamily: "monospace"
    property color foreground: "#eeeeee"
    property color background: "#111111"
    property color urgent: "#dd7788"
    property var shell: fakeShell
    property var activePopout: null
    property var visualTokens: fakeBar.visualTokens
    function showTooltip(_target, _text) {}
    function hideTooltip(_target) {}
    function requestPopout(owner) { activePopout = owner }
  }

  Component {
    id: slotWidgetComponent
    Item { visible: true; implicitWidth: 20; implicitHeight: 20 }
  }

  Item {
    id: positiveSlotBar
    visible: false
    property bool vertical: false
    property int barSize: 35
    property string position: "top"
    property var activePopout: null
    property var visualTokens: null
    property var pluginRegistry: null
    property int releaseCalls: 0
    property int hideCalls: 0
    property int unregisterCalls: 0
    function entryId(entry) { return String(entry.id || "") }
    function entrySettings(_entry) { return ({}) }
    function registeredWidgetComponent(_id) { return slotWidgetComponent }
    function registerModuleSlot(_slot) {}
    function unregisterModuleSlot(_slot) { unregisterCalls++ }
    function hideTooltip(_owner) { hideCalls++ }
    function releasePopout(_owner) { releaseCalls++ }
  }

  Item {
    id: missingSlotBar
    visible: false
    property bool vertical: false
    property int barSize: 35
    property string position: "top"
    property var activePopout: null
    property var visualTokens: null
    property var pluginRegistry: null
    property int hideCalls: 0
    property int unregisterCalls: 0
    function entryId(entry) { return String(entry.id || "") }
    function entrySettings(_entry) { return ({}) }
    function registeredWidgetComponent(_id) { return slotWidgetComponent }
    function registerModuleSlot(_slot) {}
    function unregisterModuleSlot(_slot) { unregisterCalls++ }
    function hideTooltip(_owner) { hideCalls++ }
  }

  QuickAccess.HearthstonePickerView {
    id: hearthstoneProbe
    visible: false
    width: 1920
    height: 1080
    bar: fakeBar
    controller: fakePickerController
  }

  QuickAccess.TanzakuPickerView {
    id: tanzakuProbe
    visible: false
    width: 1920
    height: 1080
    bar: fakeBar
    controller: fakePickerController
  }

  QuickAccess.TanzakuPickerView {
    id: imageWindowTanzaku
    visible: false
    width: 1920
    height: 1080
    bar: fakeBar
    controller: imageWindowController
  }

  QuickAccess.HearthstonePickerView {
    id: imageWindowHearthstone
    visible: false
    width: 1920
    height: 1080
    bar: fakeBar
    controller: imageWindowController
  }

  QuickAccess.CarouselPickerView {
    id: imageWindowCarousel
    visible: false
    width: 1920
    height: 1080
    bar: fakeBar
    controller: imageWindowController
  }

  QuickAccess.Service {
    id: quickAccessService
    shell: fakeShell
    omarchyPath: "/tmp/shibumi-test-omarchy"
    runtimeWorkersEnabled: false
    presentationEnabled: true
    screenListOverride: [firstScreen, secondScreen]
  }

  Window {
    id: presentationWindow
    visible: true
    width: 1280
    height: 720

    QuickAccess.PickerOverlay {
      id: presentationProbe
      anchors.fill: parent
      bar: quickAccessService.pickerPresentation
      controller: quickAccessService
    }
  }

  Loader {
    id: firstLoader
    active: true
    sourceComponent: Component {
      QuickAccess.BarWidget {
        bar: fakeBar
        settings: root.quickSettings
        targetScreenOverride: firstScreen
      }
    }
  }

  Loader {
    id: secondLoader
    active: true
    sourceComponent: Component {
      QuickAccess.BarWidget {
        bar: fakeBar
        targetScreenOverride: secondScreen
      }
    }
  }

  Loader {
    id: missingPopoutLoader
    active: true
    sourceComponent: Component {
      QuickAccess.BarWidget {
        bar: missingPopoutBar
        quickAccessServiceOverride: quickAccessService
        targetScreenOverride: secondScreen
      }
    }
  }

  Loader {
    id: positiveSlotLoader
    active: true
    sourceComponent: Component {
      BarCore.WidgetSlot {
        bar: positiveSlotBar
        entry: ({ id: "fixture.positive" })
      }
    }
  }

  Loader {
    id: missingSlotLoader
    active: true
    sourceComponent: Component {
      BarCore.WidgetSlot {
        bar: missingSlotBar
        entry: ({ id: "fixture.missing" })
      }
    }
  }

  Timer {
    id: watchdog
    interval: 6000
    running: true
    onTriggered: root.fail("timeout in phase " + root.phase)
  }

  Timer {
    interval: 70
    repeat: true
    running: true
    onTriggered: {
      root.ticks++
      const first = firstLoader.item
      const second = secondLoader.item
      if (!first || (root.phase < 4 && !second)
          || (root.phase < 5 && (!missingPopoutLoader.item
            || !positiveSlotLoader.item || !missingSlotLoader.item))) {
        if (root.ticks >= 12) root.fail("widget loaders did not resolve")
        return
      }
      if (root.ticks < 3) return

      if (root.phase === -1) {
        const presentation = quickAccessService.pickerPresentation
        if (!quickAccessService.available || quickAccessService.bar !== scalarBar
            || "foreground" in scalarBar || "visualTokens" in scalarBar
            || String(presentation.background) !== String(Commons.Color.background)
            || String(presentation.foreground) !== String(Commons.Color.foreground)
            || String(presentation.urgent) !== String(fakeState.selectedColor)
            || presentation.fontFamily !== scalarBar.fontFamily
            || presentation.barSize !== scalarBar.barSize
            || presentation.position !== scalarBar.position)
          return root.fail("scalar Bar presentation facade")
        if (quickAccessService.screenForName(firstScreen.name) !== firstScreen
            || quickAccessService.resolveTargetScreen(firstScreen) !== firstScreen
            || quickAccessService.resolveTargetScreen(missingScreen) !== null)
          return root.fail("public screen resolution")
        if (quickAccessService.routeOmarchyAction("wallpaper", missingScreen)
              !== "native" || quickAccessService.opened
            || quickAccessService.openMode("wallpaper", missingScreen))
          return root.fail("missing-screen native fallback")
        quickAccessService.presentationEnabled = false
        if (quickAccessService.routeOmarchyAction("wallpaper", firstScreen)
              !== "native" || quickAccessService.opened)
          return root.fail("unavailable-presentation native fallback")
        quickAccessService.presentationEnabled = true
        quickAccessService.runtimeWorkersEnabled = true
        if (quickAccessService.routeOmarchyAction("wallpaper", firstScreen)
              !== "handled" || !quickAccessService.opened
            || quickAccessService.activeScreen !== firstScreen
            || !quickAccessService.overlayLoaded
            || !quickAccessService.overlayActive)
          return root.fail("valid-screen picker routing")
        quickAccessService.entries = [{
          label: "sample",
          sourcePath: root.fixtureImagePath("not-ready-sample.png"),
          thumbnailPath: "", thumbnailReady: false
        }]
        quickAccessService.updateFilter("sam")
        quickAccessService.statusText = "Copied"
        root.phase = 0
        root.ticks = 0
      } else if (root.phase === 0) {
        if (root.screenLifecycleStep === 0) {
          if (!quickAccessService.pickerWorkersRunning) {
            if (root.ticks < 12) return
            return root.fail("controlled picker worker did not start")
          }
          const filterFeedback = root.visibleText(presentationProbe, "sam")
          const statusFeedback = root.visibleText(presentationProbe, "Copied")
          if (!filterFeedback || !statusFeedback
              || String(filterFeedback.color)
                !== String(Commons.Color.menu.text)
              || String(statusFeedback.color)
                !== String(quickAccessService.pickerPresentation.urgent))
            return root.fail("typed filter or status feedback is not visible")
          const savedConfig = fakeState.config
          const savedMode = quickAccessService.mode
          const savedLoading = quickAccessService.loading
          quickAccessService.loading = false
          for (const style of ["tanzaku", "hearthstone", "carousel"]) {
            fakeState.config = ({ picker: {
              imageStyle: style === "carousel" ? "tanzaku" : style,
              mediaStyle: style
            } })
            quickAccessService.mode = style === "carousel" ? "screenshots" : "wallpaper"
            quickAccessService.updateFilter("sam")
            const feedback = root.visibleText(presentationProbe, "sam")
            if (!feedback || feedback.font.pixelSize !== Commons.Style.font.body
                || String(feedback.color) !== String(Commons.Color.menu.text))
              return root.fail("picker filter typography or color drifted: " + style)
            const field = feedback.parent
            const background = Commons.Color.menu.background
            if (String(field.color) !== String(Qt.rgba(background.r, background.g,
                  background.b, 1)))
              return root.fail("picker filter surface drifted: " + style)
            quickAccessService.updateFilter("zzq")
            if (quickAccessService.selectedEntry !== null || !feedback.visible
                || feedback.text !== "zzq"
                || !root.visibleText(presentationProbe, quickAccessService.emptyText))
              return root.fail("picker filter disappeared with no matches: " + style)
            quickAccessService.updateFilter("")
            if (feedback.visible || field.visible)
              return root.fail("empty picker filter did not hide: " + style)
          }
          fakeState.config = savedConfig
          quickAccessService.mode = savedMode
          quickAccessService.loading = savedLoading
          quickAccessService.updateFilter("sam")
          quickAccessService.screenListOverride = [replacementFirstScreen, secondScreen]
          root.screenLifecycleStep = 1
          root.ticks = 0
          return
        }
        if (quickAccessService.opened || quickAccessService.activeScreen !== null
            || quickAccessService.loading || quickAccessService.overlayLoaded
            || quickAccessService.overlayActive
            || quickAccessService.pickerWorkersRunning
            || quickAccessService.refreshScanPending) {
          if (root.ticks < 12) return
          return root.fail("removed-screen picker teardown"
            + " opened=" + quickAccessService.opened
            + " screen=" + (quickAccessService.activeScreen !== null)
            + " loading=" + quickAccessService.loading
            + " loaded=" + quickAccessService.overlayLoaded
            + " active=" + quickAccessService.overlayActive
            + " workers=" + quickAccessService.pickerWorkersRunning
            + " scanDelay=" + quickAccessService.refreshScanPending)
        }
        quickAccessService.runtimeWorkersEnabled = false
        quickAccessService.screenListOverride = [firstScreen, secondScreen]
        if (quickAccessService.routeOmarchyAction("wallpaper", secondScreen)
              !== "handled" || !quickAccessService.opened
            || quickAccessService.activeScreen !== secondScreen
            || !quickAccessService.overlayLoaded) {
          return root.fail("remaining-screen picker reopen")
        }
        quickAccessService.close()
        const customConfig = fakeState.config
        fakeState.config = ({ picker: {
          style: "default", imageStyle: "omarchy", mediaStyle: "default"
        } })
        if (quickAccessService.routeOmarchyAction("theme", firstScreen)
              !== "native" || quickAccessService.opened)
          return root.fail("Omarchy-style native fallback")
        fakeState.config = customConfig
        if (!quickAccessService.available || first.picker !== quickAccessService
            || second.picker !== quickAccessService
            || quickAccessService.pickerStyle !== "tanzaku")
          return root.fail("shared service readiness")
        if (hearthstoneProbe.dealStarted || hearthstoneProbe.dealProgress !== 0)
          return root.fail("Hearthstone deal ran before scan results")
        if (tanzakuProbe.navigationAnimationsEnabled)
          return root.fail("Tanzaku navigation animated before scan results")
        fakePickerController.requestSerial++
        fakePickerController.opened = true
        fakePickerController.filteredEntries = [
          { label: "left", sourcePath: root.fixtureImagePath("source-49.png"),
            thumbnailReady: false },
          { label: "current", sourcePath: root.fixtureImagePath("source-50.png"),
            thumbnailReady: false },
          { label: "right", sourcePath: root.fixtureImagePath("source-51.png"),
            thumbnailReady: false }
        ]
        fakePickerController.selectedIndex = 1
        if (tanzakuProbe.navigationAnimationsEnabled)
          return root.fail("Tanzaku initial layout enabled navigation animations")
        root.phase++
        root.ticks = 0
      } else if (root.phase === 1) {
        if (!tanzakuProbe.navigationAnimationsEnabled)
          return root.fail("Tanzaku navigation animations did not arm after layout")
        if (hearthstoneProbe.maxVisible !== 5
            || hearthstoneProbe.focusScale !== 1.24
            || hearthstoneProbe.spreadDegrees !== 6
            || hearthstoneProbe.dealProgress < 0.99)
          return root.fail("Hearthstone V1 presentation contract")
        if (imageWindowTanzaku.activeImageSourceCount !== 13
            || imageWindowHearthstone.activeImageSourceCount !== 13
            || imageWindowCarousel.activeImageSourceCount !== 13)
          return root.fail("picker image sources exceeded the preload window")
        if (imageWindowCarousel.itemWidth(0)
              !== imageWindowCarousel.previewWidth
            || imageWindowCarousel.itemWidth(1)
              !== imageWindowCarousel.sliceWidth
            || imageWindowCarousel.itemHeight(1)
              >= imageWindowCarousel.itemHeight(0)
            || imageWindowCarousel.sliceGap >= 0
            || imageWindowCarousel.skewOffset <= 0)
          return root.fail("Carousel did not retain its skewed-slice geometry")
        if (!first.toggleIdleInhibitor() || !first.idleInhibited
            || !second.idleInhibited || fakeIdle.stayAwake !== true
            || fakeIdle.setCalls !== 1)
          return root.fail("shared idle-inhibitor state")
        fakeIdle.stayAwake = false
        if (first.idleInhibited)
          return root.fail("external Stay Awake change did not propagate")
        fakeIdle.stayAwake = true
        first.openMode("wallpaper")
        root.phase++
        root.ticks = 0
      } else if (root.phase === 2) {
        if (!first.opened || second.opened
            || quickAccessService.activeScreenName !== firstScreen.name
            || quickAccessService.mode !== "wallpaper"
            || fakeBar.activePopout !== first)
          return root.fail("first-screen picker routing")
        const rows = []
        for (let i = 0; i < 100; i++)
          rows.push(root.fixtureImagePath("source-" + i + ".png") + "\t"
            + root.fixtureImagePath("thumb-" + i + ".png")
            + "\tentry-" + i + "\t" + root.fixtureImageDir + "\t0")
        quickAccessService.currentSelection = root.fixtureImagePath("source-50.png")
        quickAccessService.loading = true
        quickAccessService.scanComplete = false
        quickAccessService.finishCacheLoad(
          rows.join("\n"), quickAccessService.requestSerial)
        const stableEntries = quickAccessService.entries
        const initialRevision = quickAccessService.thumbnailRevision
        for (let i = 0; i < 100; i++)
          quickAccessService.noteThumbnailReady(
            root.fixtureImagePath("thumb-" + i + ".png"),
            quickAccessService.requestSerial)
        if (!quickAccessService.refreshScanPending || quickAccessService.loading
            || quickAccessService.scanComplete
            || quickAccessService.entries !== stableEntries
            || quickAccessService.thumbnailRevision !== initialRevision + 100
            || !quickAccessService.isThumbnailReady(stableEntries[99]))
          return root.fail("thumbnail warmup replaced the picker model")
        let activeSources = 0
        for (let i = 0; i < stableEntries.length; i++)
          if (quickAccessService.shouldLoadImage(stableEntries[i], i)) activeSources++
        if (quickAccessService.selectedIndex !== 50 || activeSources !== 13
            || quickAccessService.shouldLoadImage(stableEntries[43], 43))
          return root.fail("initial picker image window is not bounded")
        quickAccessService.selectIndex(57)
        let maxActiveSources = 0
        const longNavigationIndexes = [0, 25, 50, 75, 99]
        for (let navigation = 0; navigation < longNavigationIndexes.length;
            navigation++) {
          quickAccessService.selectIndex(longNavigationIndexes[navigation])
          let navigationActiveSources = 0
          for (let entryIndex = 0; entryIndex < stableEntries.length;
              entryIndex++) {
            if (quickAccessService.shouldLoadImage(
                stableEntries[entryIndex], entryIndex)) navigationActiveSources++
          }
          maxActiveSources = Math.max(maxActiveSources, navigationActiveSources)
        }
        if (maxActiveSources !== 13
            || quickAccessService.shouldLoadImage(stableEntries[50], 50)
            || !quickAccessService.shouldLoadImage(stableEntries[99], 99))
          return root.fail("picker image window grew during long navigation")
        quickAccessService.cycleStyle(1)
        second.openMode("videos")
        if (quickAccessService.pickerStyle !== "carousel"
            || quickAccessService.normalizeMediaStyle("default") !== "carousel"
            || quickAccessService.normalizeMediaStyle("unknown") !== "carousel")
          return root.fail("media default did not route to Carousel")
        quickAccessService.cycleStyle(1)
        root.phase++
        root.ticks = 0
      } else if (root.phase === 3) {
        if (quickAccessService.pickerStyle !== "tanzaku"
            || quickAccessService.wallpaperPickerStyle !== "hearthstone"
            || quickAccessService.mediaPickerStyle !== "tanzaku"
            || fakeState.revision !== 2 || first.opened || !second.opened
            || quickAccessService.activeScreenName !== secondScreen.name
            || quickAccessService.mode !== "videos"
            || fakeBar.activePopout !== second)
          return root.fail("style persistence or second-screen routing")
        second.close()
        fakeState.setImagePickerStyleFor("theme", "hearthstone")
        fakeState.setImagePickerStyleFor("wallpaper", "omarchy")
        if (quickAccessService.routeOmarchyAction("theme", firstScreen) !== "handled"
            || quickAccessService.routeOmarchyAction("wallpaper", firstScreen) !== "native"
            || !quickAccessService.needsImagePicker)
          return root.fail("mixed picker routes")
        quickAccessService.openMode("theme", firstScreen)
        const imageSerial = quickAccessService.requestSerial
        fakeState.deferImageWrite = true
        if (!quickAccessService.cycleStyle(1)
            || quickAccessService.themePickerStyle !== "hearthstone"
            || !quickAccessService.usingOfficialPicker
            || !quickAccessService.opened
            || quickAccessService.mode !== "theme"
            || quickAccessService.activeScreenName !== firstScreen.name
            || quickAccessService.requestSerial !== imageSerial + 2)
          return root.fail("live switch to official image picker")
        fakeState.deferImageWrite = false
        fakeState.setImagePickerStyleFor("theme", "omarchy")
        quickAccessService.close()
        root.phase++
        root.ticks = 0
      } else if (root.phase === 4) {
        if (quickAccessService.opened || fakeBar.activePopout !== null
            || quickAccessService.loading)
          return root.fail("picker close lifecycle")
        fakeState.setImagePickerStyleFor("wallpaper", "tanzaku")
        const missingWidget = missingPopoutLoader.item
        if (!missingWidget || !missingWidget.openMode("wallpaper"))
          return root.fail("missing-popout widget did not open")
        missingWidget.close()
        positiveSlotBar.activePopout = positiveSlotLoader.item.activeItem
        missingSlotBar.activePopout = missingSlotLoader.item.activeItem
        secondLoader.active = false
        missingPopoutLoader.active = false
        positiveSlotLoader.active = false
        missingSlotLoader.active = false
        root.quickSettings = ({ displayMode: "text" })
        root.phase++
        root.ticks = 0
      } else if (root.phase === 5) {
        if (secondLoader.item !== null || missingPopoutLoader.item !== null
            || positiveSlotLoader.item !== null || missingSlotLoader.item !== null
            || positiveSlotBar.releaseCalls !== 1
            || positiveSlotBar.hideCalls !== 1
            || positiveSlotBar.unregisterCalls !== 1
            || missingSlotBar.hideCalls !== 1
            || missingSlotBar.unregisterCalls !== 1
            || fakeBar.releaseCalls < 1
            || !first.idleInhibited || !first.textMode || first.compact
            || first.displayMode !== "text")
          return root.fail("widget teardown or shared state retention")
        root.quickSettings = ({ displayMode: "icon" })
        root.phase++
        root.ticks = 0
      } else if (root.phase === 6) {
        if (!first.compact || first.textMode
            || first.displayMode !== "icon")
          return root.fail("quick-access display modes")
        if (!quickAccessService.startSelectionAction("wallpaper", "broken.jpg",
            ["bash", "-c", "cat >/dev/null; printf 'denied by fixture\\n' >&2; exit 7"]))
          return root.fail("failed wallpaper action did not start")
        root.phase++
        root.ticks = 0
      } else {
        if (quickAccessService.actionRunning) return
        if (root.phase === 7) {
          if (quickAccessService.lastActionFailure
              !== "Could not apply broken.jpg. denied by fixture")
            return root.fail("failed wallpaper action was not reported")
          if (!quickAccessService.startSelectionAction("theme", "broken-theme",
              ["bash", "-c", "cat >/dev/null; printf 'theme denied by fixture\\n' >&2; exit 8"]))
            return root.fail("failed theme action did not start")
          root.phase++
          root.ticks = 0
        } else {
          if (quickAccessService.lastActionFailure
              !== "Could not apply broken-theme. theme denied by fixture")
            return root.fail("failed theme action was not reported")
          if (root.phase === 8) {
            quickAccessService.mode = "theme"
            quickAccessService.filterText = ""
            quickAccessService.entries = [{ directory: root.fixtureImageDir }]
            root.phase++
            return
          }
          if (!quickAccessService.selectedThemePalette.length) return
          if (quickAccessService.selectedThemePalette.join(",") !== "#f38ba8,#a6e3a1,#f9e2af,#89b4fa,#f5c2e7,#94e2d5")
            return root.fail("theme palette is not ANSI 1–6: " + quickAccessService.selectedThemePalette)
          stop()
          watchdog.stop()
          console.log("quick access plugin smoke passed")
          Qt.quit()
        }
      }
    }
  }
}
