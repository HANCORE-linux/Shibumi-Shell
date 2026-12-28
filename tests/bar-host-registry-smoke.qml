import QtQuick
import Quickshell
import "hancore.shibumi.bar" as BarPlugin
import "hancore.shibumi.bar/core/LayoutModel.js" as LayoutModel
import "fixtures" as Fixtures
import "Commons" as Commons

ShellRoot {
  id: root
  readonly property bool splitCenter: "centerEnd" in Commons.Util.normalizeLayout({})

  property int attempts: 0
  property int stage: 0
  property int tooltipStage: 0
  property int screensaverStage: 0
  property bool mutationAdmissionChecked: false
  property var retainedItems: []
  property var inlineStateItem: null
  property var inlineStateSlot: null
  property var legacyRegistrySavedState: null
  property var legacyRegistrySavedLayout: null
  property var legacyRegistrySavedShell: null
  property var legacyRegistrySavedPlugins: null
  property int legacyRegistryRevisionBefore: -1
  property string commandMarker: testCommandMarker

  QtObject {
    id: admissionLayoutSession
    property string screenName: "admission-screen"
    property int calls: 0
    function setEditing(_enabled) {
      calls++
      return true
    }
  }

  Fixtures.PluginRemovalChecks {
    id: removalChecks
    bar: hostBar
  }

  Fixtures.CloneSelectionChecks {
    id: cloneChecks
    bar: hostBar
    host: fakeShell
    stateOwner: stateService
    fixtureDir: root.commandMarker.slice(0, root.commandMarker.lastIndexOf("/")) + "/fixtures"
  }

  Fixtures.StateRestoreChecks {
    id: restoreChecks
    bar: hostBar
    stateOwner: stateService
  }

  Fixtures.LayoutRestoreChecks {
    id: layoutRestoreChecks
    referenceBar: hostBar
  }

  function fail(message) {
    console.error("bar-host-registry-smoke:", message)
    Qt.exit(1)
    throw new Error(message)
  }

  function verifyMutationAdmission() {
    if (typeof hostBar.panelWidgetIdAt !== "function") return false
    const savedSlots = hostBar.moduleSlots
    const panel = {visible:true,opened:false,open:function(){this.opened=true},close:function(){this.opened=false}}
    const slot = (id, edge, x, screen) => ({moduleName:id,hostFixedEdge:edge,screenName:screen,visible:true,width:20,height:20,activeItem:Object.assign({},panel),mapToItem:function(){return {x:x,y:0}}})
    const first = slot("hancore.shibumi.control-center","start",10,"A"), second = slot("example.panel","start",50,"A")
    const grouped = slot("status", "start", 30, "A"), skip = slot("actions", "start", 20, "A")
    const child = Object.assign({}, panel)
    Object.assign(grouped.activeItem, {updatePresented: true, updateWidget: child})
    skip.activeItem.tabStop = false
    hostBar.moduleSlots = [second, grouped, first, skip]
    if (!hostBar.switchPanelFrom(first.activeItem, 1) || !child.opened || skip.activeItem.opened
        || !hostBar.switchPanelFrom(child, 1) || !grouped.activeItem.opened
        || !hostBar.switchPanelFrom(grouped.activeItem, 1) || !second.activeItem.opened
        || !hostBar.switchPanelFrom(child, -1) || !first.activeItem.opened)
      fail("Tab must follow slot positions, visiting children first and skipping actions")
    first.activeItem.close()
    hostBar.moduleSlots = [second,slot("hancore.shibumi.control-center","start",10,"B"),first,slot("center.panel","center",20,"A"),slot("right.panel","end",20,"A")]
    if (hostBar.panelWidgetIdAt("left",1) !== first.moduleName || hostBar.panelWidgetIdAt("left",2) !== second.moduleName || hostBar.panelWidgetIdAt("left",3) !== "") return false
    if (!hostBar.summonBarWidget(hostBar.panelWidgetIdAt("left",1),"A") || !first.activeItem.opened) return false
    second.activeItem.visible = false
    if (hostBar.panelWidgetIdAt("left",2) !== "" || hostBar.panelWidgetIdAt("left",0) !== "" || hostBar.panelWidgetIdAt("tray",1) !== "") return false
    if (hostBar.panelWidgetIdAt("centerBegin",1) !== "center.panel" || hostBar.panelWidgetIdAt("right",1) !== "right.panel") return false
    first.width = 0; if (hostBar.panelWidgetIdAt("left",1) !== "hancore.shibumi.control-center") return false
    hostBar.moduleSlots = []
    if (typeof hostBar.drawn !== "function" || hostBar.drawn()) return false
    hostBar.moduleSlots = [first]; first.width = 20
    const windows = Array.from(hostBar.resources).find(item => "instances" in item && "delegate" in item)
    if (windows.instances.length !== 2 || hostBar.drawn()) fail("drawn must wait for two windows: " + windows.instances.length)
    const saved = stateService.config
    function select(names) {
      stateService.config = Object.assign({}, saved, {presentation: {monitors: names}})
      return windows.instances.filter(output => output.item).map(output => output.modelData.name).join()
    }
    if (select(["B"]) !== "B" || hostBar.validHostOutputCount !== 2
        || select(["missing"]) !== "A,B" || select(["A", "missing"]) !== "A"
        || select([]) !== "A,B") fail("monitor selection or disconnected fallback")
    stateService.config = saved
    const [a, b] = windows.instances.map(output => output.item)
    if (!a || !b || !("presented" in a)) fail("bar window first-frame flag missing")
    a.presented = true; if (hostBar.drawn()) fail("second window needs its first frame")
    b.presented = true; if (!hostBar.drawn()) fail("presented windows not ready")
    b.presented = false; b.visible = false; if (hostBar.drawn()) fail("valid not-yet-visible window released cover")
    b.validScreen = false; if (!hostBar.drawn()) fail("invalid placeholder window blocked cover")
    a.validScreen = false; hostBar.moduleSlots = []; if (hostBar.drawn()) fail("no countable windows bypassed the slot rule"); a.validScreen = true; hostBar.moduleSlots = [first]
    hostBar.barToggledOff = true; hostBar.moduleSlots = []; if (!hostBar.drawn()) fail("hidden bar blocked cover"); hostBar.barToggledOff = false; hostBar.moduleSlots = [first]; windows.model = []
    if (!hostBar.drawn()) return false
    first.width = 0; if (hostBar.drawn()) return false
    first.width = 20; first.visible = false; if (hostBar.drawn()) return false
    hostBar.moduleSlots = savedSlots
    const originalLayout = JSON.parse(JSON.stringify(hostBar.layoutConfig))
    const originalShell = JSON.parse(JSON.stringify(fakeShell.shellConfig))
    const configuredLayout = JSON.parse(JSON.stringify(originalLayout))
    configuredLayout.center = [{ id: "omarchy.clock", shibumiModule: true }]
    hostBar.layoutConfig = configuredLayout
    const configuredShell = JSON.parse(JSON.stringify(originalShell))
    configuredShell.bar.layout = JSON.parse(JSON.stringify(configuredLayout))
    fakeShell.shellConfig = configuredShell
    const stateBefore = JSON.stringify(stateService.config)
    const shellBefore = JSON.stringify(fakeShell.shellConfig)
    const stateRevisionBefore = stateService.revision
    const configWritesBefore = fakeShell.configWrites
    const enableCallsBefore = fakePluginRegistry.enableCalls
    const editingCallsBefore = admissionLayoutSession.calls
    let callbackCalled = false
    hostBar.registerLayoutSession(admissionLayoutSession)
    hostBar.shutdownPrepared = true
    const rejected = !hostBar.mutationAdmissionReady
      && hostBar.setWidgetAppearance("G1", "separator", "true")
        === "not-ready"
      && hostBar.setWidgetAppearanceForVariant(
        "G1", "v1", "compact", "true") === "not-ready"
      && !hostBar.setStyle("shibumi")
      && !hostBar.setBarPosition("bottom")
      && !hostBar.setLayoutEditing(true, "admission-screen")
      && !hostBar.setAllSplits(true)
      && !hostBar.addV1Slot("center")
      && !hostBar.removeV1Slot("left")
      && !hostBar.layoutController.moveGroupToSlot("G1", "right", 0)
      && !hostBar.resetBarLayout()
      && !hostBar.setWidgetGroupVariantStates({
        G1: { v1: false, v2: false }
      })
      && !hostBar.setBarWidgetInstalled("omarchy.clock", true, "right")
      && !hostBar.removeWidgetFamilyAlternatives("G8")
      && !hostBar.restoreWidgetFamilyProviderStates({
        G8: { v1: true, v2: true }
      })
      && !hostBar.runWithControlCenterRestore(function() {
        callbackCalled = true
        return true
      }, "bars", false, null, "")
    hostBar.shutdownPrepared = false
    const preserved = rejected && hostBar.mutationAdmissionReady && !callbackCalled
      && JSON.stringify(stateService.config) === stateBefore
      && JSON.stringify(fakeShell.shellConfig) === shellBefore
      && stateService.revision === stateRevisionBefore
      && fakeShell.configWrites === configWritesBefore
      && fakePluginRegistry.enableCalls === enableCallsBefore
      && admissionLayoutSession.calls === editingCallsBefore
    hostBar.unregisterLayoutSession(admissionLayoutSession)
    hostBar.layoutConfig = originalLayout
    fakeShell.shellConfig = originalShell
    return preserved
  }

  function verifyTransparencyContract() {
    const trueBarConfig = JSON.parse(JSON.stringify(hostBar.barConfig))
    const trueStoredConfig = JSON.stringify(fakeShell.shellConfig)
    if (trueBarConfig.transparent !== true
        || fakeShell.shellConfig.bar.transparent !== true) {
      fail("enabled stock transparency preference was not present in the fixture")
      return false
    }

    hostBar.applyBarConfig()
    hostBar.setRequestedTransparency(true)
    if (hostBar.requestedTransparent || hostBar.transparent) {
      fail("barConfig.transparent=true made Shibumi transparent")
      return false
    }
    if (JSON.stringify(hostBar.barConfig) !== JSON.stringify(trueBarConfig)
        || JSON.stringify(fakeShell.shellConfig) !== trueStoredConfig) {
      fail("Shibumi rewrote the enabled stock transparency preference")
      return false
    }

    const originalState = JSON.parse(JSON.stringify(stateService.config))
    const variants = [
      { shellStyle: "shibumi", v2: false },
      { shellStyle: "full", v2: true },
      { shellStyle: "fit", v2: true },
      { shellStyle: "dock", v2: true },
      { shellStyle: "notch", v2: true }
    ]
    for (let index = 0; index < variants.length; index++) {
      const next = JSON.parse(JSON.stringify(originalState))
      if (!next.presentation) next.presentation = ({})
      next.presentation.shellStyle = variants[index].shellStyle
      stateService.config = next
      if (hostBar.layoutController.v2Mode !== variants[index].v2
          || hostBar.requestedTransparent || hostBar.transparent) {
        fail((variants[index].v2 ? "V2" : "V1")
          + " did not remain opaque")
        return false
      }
    }
    stateService.config = originalState

    const falseBarConfig = JSON.parse(JSON.stringify(trueBarConfig))
    falseBarConfig.transparent = false
    const falseShellConfig = JSON.parse(JSON.stringify(fakeShell.shellConfig))
    falseShellConfig.bar.transparent = false
    fakeShell.shellConfig = falseShellConfig
    const falseStoredConfig = JSON.stringify(fakeShell.shellConfig)
    hostBar.barConfig = falseBarConfig
    hostBar.applyBarConfig()
    hostBar.setRequestedTransparency(false)
    if (hostBar.requestedTransparent || hostBar.transparent
        || hostBar.barConfig.transparent !== false
        || JSON.stringify(fakeShell.shellConfig) !== falseStoredConfig) {
      fail("disabled stock transparency preference changed behavior")
      return false
    }

    trueBarConfig.transparent = true
    const restoredShellConfig = JSON.parse(JSON.stringify(fakeShell.shellConfig))
    restoredShellConfig.bar.transparent = true
    fakeShell.shellConfig = restoredShellConfig
    hostBar.barConfig = trueBarConfig
    hostBar.applyBarConfig()
    return !hostBar.requestedTransparent && !hostBar.transparent
  }

  function verifyV1RemovalAmbiguity() {
    const savedState = JSON.parse(JSON.stringify(stateService.config))
    const savedShell = JSON.parse(JSON.stringify(fakeShell.shellConfig))
    const savedLayout = hostBar.currentLayoutSnapshot()
    try {
      const withCenter = LayoutModel.addSlot(LayoutModel.defaultOrder(), "center")
      const pair = LayoutModel.moveGroupToSlot(withCenter, "G4", "center", 1)
      const pairSplits = LayoutModel.resizeSplits(LayoutModel.defaultSplits(), pair)
      const added = LayoutModel.addDynamicGroup(pair, pairSplits, "example.outer", "left")
      const swapped = LayoutModel.swapGroups(added.order, "G:example.outer", "G8")
      const state = JSON.parse(JSON.stringify(savedState))
      state.presentation.shellStyle = "shibumi"
      state.order = swapped
      state.splits = added.splits
      stateService.config = state
      hostBar.layoutConfig = { left: [{ id: "example.outer", shibumiModule: true }], center: [], right: [] }
      fakeShell.shellConfig.bar.layout = JSON.parse(JSON.stringify(hostBar.layoutConfig))
      const before = JSON.stringify({ state: stateService.config, shell: fakeShell.shellConfig,
        layout: hostBar.layoutConfig, revision: stateService.revision, writes: fakeShell.configWrites,
        enables: fakePluginRegistry.enableCalls })
      if (!removalChecks.verify("example.outer", true)
          || !hostBar.canRemoveBarWidget("example.outer")
          || !hostBar.removeBarWidgetAndRestoreFamilies("example.outer", []))
        return root.fail("ambiguous provider removal was refused")
      hostBar.layoutConfig = JSON.parse(JSON.stringify(fakeShell.shellConfig.bar.layout))
      if (JSON.stringify(stateService.config.order) !== JSON.stringify(Object.assign({}, swapped, { center: ["", swapped.center[1]] }))
          || JSON.stringify(stateService.config.splits) !== JSON.stringify(added.splits)
          || hostBar.layoutConfig.left.some(entry => entry.id === "example.outer") || fakePluginRegistry.enableCalls !== JSON.parse(before).enables
          || fakeShell.configWrites !== JSON.parse(before).writes + 1 || stateService.revision !== JSON.parse(before).revision + 1)
        return root.fail("ambiguous provider removal: " + JSON.stringify({ order: stateService.config.order, splits: stateService.config.splits, left: hostBar.layoutConfig.left, enables: fakePluginRegistry.enableCalls - JSON.parse(before).enables, writes: fakeShell.configWrites - JSON.parse(before).writes, revision: stateService.revision - JSON.parse(before).revision }))
    } finally {
      stateService.config = savedState
      fakeShell.shellConfig = savedShell
      hostBar.layoutConfig = savedLayout
    }
    return true
  }

  function verifyV1FamilyCapacity() {
    const savedState = JSON.parse(JSON.stringify(stateService.config))
    const savedLayout = hostBar.currentLayoutSnapshot()
    const savedShell = JSON.parse(JSON.stringify(fakeShell.shellConfig))
    const savedRegistry = fakePluginRegistry.installedPlugins
    const installed = Object.assign({}, savedRegistry)
    const extras = ["example.one", "example.two", "example.three", "example.four"]
    for (const id of extras.concat(["example.fifth", "omarchy.audio"]))
      installed[id] = { id: id, kinds: ["bar-widget"],
        entryPoints: { barWidget: "Fixture.qml" } }
    for (const capability of ["audio", "clock"]) {
      const id = "example.multi-" + capability
      installed[id] = { id: id, kinds: ["bar-widget"],
        entryPoints: { barWidget: "Fixture.qml" },
        barWidget: { allowMultiple: true, semanticCapabilities: [capability] } }
    }
    fakePluginRegistry.installedPlugins = installed
    const fullOrder = LayoutModel.defaultOrder()
    fullOrder.left.push("G:example.one", "G:example.two")
    fullOrder.right.push("G:example.three", "G:example.four")
    const movedOrder = LayoutModel.swapGroups(fullOrder, "G6", "G11")
    const splits = LayoutModel.allSplits(true, movedOrder)
    const next = JSON.parse(JSON.stringify(savedState))
    next.presentation.shellStyle = "shibumi"
    next.order = movedOrder
    next.splits = splits
    next.widgets.G6 = { enabledV1: true, enabledV2: true }
    stateService.config = next
    const fullLayout = {
      left: extras.slice(0, 2).map(id => ({ id: id, shibumiModule: true })),
      center: [],
      right: extras.slice(2).map(id => ({ id: id, shibumiModule: true }))
    }
    hostBar.layoutConfig = fullLayout
    fakeShell.shellConfig.bar.layout = JSON.parse(JSON.stringify(fullLayout))
    const orderBefore = JSON.stringify(stateService.config.order)
    const splitsBefore = JSON.stringify(stateService.config.splits)
    const v2Before = JSON.stringify(stateService.config.v2Layout)
    const stateBefore = JSON.stringify(stateService.config)
    const shellBefore = JSON.stringify(fakeShell.shellConfig)
    const enableCallsBefore = fakePluginRegistry.enableCalls
    for (const id of ["example.multi-audio", "example.multi-clock"]) {
      if (hostBar.setBarWidgetInstalled(id, true, "left")
          || JSON.stringify(stateService.config) !== stateBefore
          || JSON.stringify(fakeShell.shellConfig) !== shellBefore
          || JSON.stringify(hostBar.layoutConfig) !== JSON.stringify(fullLayout)
          || fakePluginRegistry.enableCalls !== enableCallsBefore
          || hostBar.unassignedLayoutEntries("left").length !== 0
          || hostBar.unassignedLayoutEntries("center").length !== 0)
        return root.fail("V1 multi-instance family replacement did not refuse atomically")
    }
    if (!hostBar.setBarWidgetInstalled("omarchy.audio", true, "left"))
      return root.fail("full V1 layout rejected slot-neutral audio replacement")
    hostBar.layoutConfig = JSON.parse(JSON.stringify(fakeShell.shellConfig.bar.layout))
    if (hostBar.v1FamilySlotBindings.G6 !== "omarchy.audio"
        || hostBar.layoutController.groupLocation("G6").region !== "right"
        || hostBar.layoutController.groupLocation("G:omarchy.audio") !== null
        || JSON.stringify(stateService.config.order) !== orderBefore
        || JSON.stringify(stateService.config.splits) !== splitsBefore
        || JSON.stringify(stateService.config.v2Layout) !== v2Before
        || !hostBar.reconcileV1PluginGroups()
        || hostBar.unassignedLayoutEntries("left").length !== 0
        || hostBar.unassignedLayoutEntries("right").length !== 0)
      return root.fail("family replacement moved slots, splits, V2 or duplicated a provider")
    for (const id of extras) {
      if (!hostBar.layoutController.groupLocation("G:" + id))
        return root.fail("family replacement displaced an unrelated dynamic provider")
    }
    const rejectedLayout = JSON.stringify(fakeShell.shellConfig.bar.layout)
    const rejectedState = JSON.stringify(stateService.config)
    if (hostBar.setBarWidgetInstalled("example.fifth", true, "left")
        || JSON.stringify(fakeShell.shellConfig.bar.layout) !== rejectedLayout
        || JSON.stringify(stateService.config) !== rejectedState)
      return root.fail("genuinely additive fifth provider did not fail atomically")
    if (!hostBar.removeBarWidgetAndRestoreFamilies("omarchy.audio", ["G6"]))
      return root.fail("slot-neutral family restore failed")
    hostBar.layoutConfig = JSON.parse(JSON.stringify(fakeShell.shellConfig.bar.layout))
    if (hostBar.v1FamilySlotBindings.G6
        || !stateService.groupEnabledForVariant("G6", "v1")
        || JSON.stringify(stateService.config.order) !== orderBefore)
      return root.fail("family restore did not retain the original fixed slot")

    // Existing explicit placements are not migrated. If a later replacement
    // fails, restore their exact order/splits rather than re-allocating them.
    const legacy = JSON.parse(JSON.stringify(stateService.config))
    legacy.order.right[legacy.order.right.indexOf("G:example.four")] = "G:example.battery"
    legacy.widgets.G12 = { enabledV1: false, enabledV2: false }
    legacy.widgets.G14 = { enabledV1: true, enabledV2: true }
    stateService.config = legacy
    const legacyLayout = JSON.parse(JSON.stringify(fullLayout))
    legacyLayout.right[1].id = "example.battery"
    hostBar.layoutConfig = legacyLayout
    fakeShell.shellConfig.bar.layout = JSON.parse(JSON.stringify(legacyLayout))
    const legacyOrder = JSON.stringify(stateService.config.order)
    const legacySplits = JSON.stringify(stateService.config.splits)
    if (hostBar.v1FamilySlotBindings.G12 || !hostBar.reconcileV1PluginGroups()
        || JSON.stringify(stateService.config.order) !== legacyOrder)
      return root.fail("existing family placement was migrated")
    stateService.rejectGroupVariantStates = true
    const accepted = hostBar.setBarWidgetInstalled("omarchy.power", true, "right")
    stateService.rejectGroupVariantStates = false
    if (accepted || JSON.stringify(stateService.config.order) !== legacyOrder
        || JSON.stringify(stateService.config.splits) !== legacySplits
        || JSON.stringify(fakeShell.shellConfig.bar.layout) !== JSON.stringify(legacyLayout)
        || !stateService.groupEnabledForVariant("G14", "v1"))
      return root.fail("rejected legacy family replacement did not restore exact layout")

    const v2State = JSON.parse(JSON.stringify(stateService.config))
    v2State.presentation.shellStyle = "full"
    stateService.config = v2State
    if (!hostBar.setBarWidgetInstalled("example.multi-audio", true, "left"))
      return root.fail("V1 multi-instance refusal leaked into V2")
    hostBar.layoutConfig = JSON.parse(JSON.stringify(fakeShell.shellConfig.bar.layout))
    if (!hostBar.unassignedLayoutEntries("left").some(
          entry => entry.id === "example.multi-audio"))
      return root.fail("V2 multi-instance family behavior changed")

    fakePluginRegistry.installedPlugins = savedRegistry
    stateService.config = savedState
    hostBar.layoutConfig = savedLayout
    fakeShell.shellConfig = savedShell
    return true
  }

  QtObject {
    id: stateService

    property bool ready: true
    property bool writePending: false
    property int writeSerial: 0
    signal persistenceSettled(int throughSerial, string result)
    property int revision: 0
    property var config: ({
      widgets: ({
        "G:example.inline-state": {
          groupOwned: "keep", collision: "same"
        }
      }),
      presentation: {
        border: true,
        shadow: false,
        frost: false,
        radius: "large"
      },
      reactor: { mode: 0 }
    })
    onConfigChanged: revision++

    readonly property color selectedColor: "#55aa77"
    property bool rejectGroupVariantStates: false
    property int separatorToggleCount: 0
    readonly property var appearanceKeys: [
      "displayMode", "compact", "mediaStyle", "color", "colorMode", "tone",
      "widgetBorder", "widgetBorderWidth", "widgetBorderColor",
      "widgetBorderUsesSurfaceColor", "widgetPadding", "widgetRadius",
      "surfaceOpacity"
    ]

    function groupSettingsForVariant(groupId, _variant) {
      return config.widgets ? config.widgets[String(groupId || "")] || ({})
        : ({})
    }

    function setLayout(order, splits) {
      const next = JSON.parse(JSON.stringify(config))
      next.order = order
      next.splits = splits
      config = next
      return true
    }

    function setV2Layout(value) {
      if (!value || !value.left || !value.center || !value.right)
        return false
      const next = JSON.parse(JSON.stringify(config))
      next.v2Layout = JSON.parse(JSON.stringify(value))
      publishConfig(next)
      return true
    }

    function publishConfig(next) {
      config = next
      const shellConfig = JSON.parse(JSON.stringify(fakeShell.shellConfig))
      if (!shellConfig.bar) shellConfig.bar = ({})
      shellConfig.bar.shibumi = next
      fakeShell.shellConfig = shellConfig
    }

    function setGroupSetting(groupId, key, value) {
      const next = JSON.parse(JSON.stringify(config))
      if (!next.widgets) next.widgets = ({})
      if (!next.widgets[groupId]) next.widgets[groupId] = ({})
      if (next.widgets[groupId][key] === value) return false
      next.widgets[groupId][key] = value
      publishConfig(next)
      return true
    }

    function setGroupEnabledForVariant(groupId, variant, enabled) {
      if (["v1", "v2"].indexOf(variant) < 0
          || typeof enabled !== "boolean") return false
      const next = JSON.parse(JSON.stringify(config))
      if (!next.widgets) next.widgets = ({})
      if (!next.widgets[groupId]) next.widgets[groupId] = ({})
      const key = variant === "v2" ? "enabledV2" : "enabledV1"
      if (next.widgets[groupId][key] === enabled) return false
      next.widgets[groupId][key] = enabled
      publishConfig(next)
      return true
    }

    function setGroupVariantStates(stateValues) {
      if (rejectGroupVariantStates || !stateValues
          || Object.keys(stateValues).length === 0) return false
      const next = JSON.parse(JSON.stringify(config))
      if (!next.widgets) next.widgets = ({})
      let changed = false
      const groups = Object.keys(stateValues)
      for (let index = 0; index < groups.length; index++) {
        const group = groups[index]
        const states = stateValues[group]
        if (!states || typeof states.v1 !== "boolean"
            || typeof states.v2 !== "boolean") return false
        if (!next.widgets[group]) next.widgets[group] = ({})
        if (next.widgets[group].enabledV1 !== states.v1
            || next.widgets[group].enabledV2 !== states.v2) changed = true
        next.widgets[group].enabledV1 = states.v1
        next.widgets[group].enabledV2 = states.v2
      }
      if (!changed) return false
      publishConfig(next)
      return true
    }

    function setGroupsEnabledForAllVariants(groupValues, enabled) {
      if (!Array.isArray(groupValues) || groupValues.length === 0
          || typeof enabled !== "boolean") return false
      const states = ({})
      for (let index = 0; index < groupValues.length; index++) {
        const group = String(groupValues[index] || "")
        if (group === "") return false
        states[group] = { v1: enabled, v2: enabled }
      }
      return setGroupVariantStates(states)
    }

    function groupEnabledForVariant(groupId, variant) {
      const settings = config.widgets && config.widgets[groupId]
        ? config.widgets[groupId] : ({})
      const key = variant === "v2" ? "enabledV2" : "enabledV1"
      return Object.prototype.hasOwnProperty.call(settings, key)
        ? settings[key] !== false : settings.enabled !== false
    }

    function setGroupAppearanceSettingForVariant(
        groupId, variant, key, value) {
      if (["v1", "v2"].indexOf(variant) < 0
          || appearanceKeys.indexOf(key) < 0) return false
      const next = JSON.parse(JSON.stringify(config))
      if (!next.widgets) next.widgets = ({})
      if (!next.widgets[groupId]) next.widgets[groupId] = ({})
      const settings = next.widgets[groupId]
      if (!settings.appearance) settings.appearance = ({})
      if (!settings.appearance[variant]) settings.appearance[variant] = ({})
      if (settings.appearance[variant][key] === value) return false
      settings.appearance[variant][key] = value
      publishConfig(next)
      return true
    }

    function toggleGroupSeparator(groupId) {
      const group = String(groupId || "")
      if (group === "") return false
      const next = JSON.parse(JSON.stringify(config))
      if (!next.widgets) next.widgets = ({})
      if (!next.widgets[group]) next.widgets[group] = ({})
      next.widgets[group].separator = next.widgets[group].separator !== true
      separatorToggleCount++
      publishConfig(next)
      return true
    }

    function groupEnabled(groupId) {
      const settings = config.widgets && config.widgets[groupId]
        ? config.widgets[groupId] : ({})
      const variant = String(config.presentation.shellStyle || "shibumi")
        === "shibumi" ? "v1" : "v2"
      const key = variant === "v2" ? "enabledV2" : "enabledV1"
      return Object.prototype.hasOwnProperty.call(settings, key)
        ? settings[key] !== false : settings.enabled !== false
    }

    function resetLayout() { return false }
  }

  QtObject {
    id: reactorService
    readonly property int mode: 0
  }

  QtObject {
    id: idleService
    property bool screensaverStartedThisCycle: false
  }

  QtObject {
    id: fakePopout
    property int closeCount: 0

    function close() {
      closeCount++
      hostBar.releasePopout(fakePopout)
    }
  }

  QtObject { id: firstConnectedPanelOwner }
  QtObject { id: secondConnectedPanelOwner }
  QtObject { id: restoreOwnerA }
  QtObject { id: restoreOwnerB }

  QtObject {
    id: outputAFirst
    property int closeCount: 0
    function close() {
      closeCount++
      hostBar.releasePopout(outputAFirst, "DP-1")
    }
  }
  QtObject {
    id: outputASecond
    property int closeCount: 0
    function close() {
      closeCount++
      hostBar.releasePopout(outputASecond, "DP-1")
    }
  }
  QtObject {
    id: outputBFirst
    property int closeCount: 0
    function close() {
      closeCount++
      hostBar.releasePopout(outputBFirst, "HDMI-A-1")
    }
  }

  QtObject {
    id: fakeShell

    property var bar: null
    property var shellConfig: ({
      bar: ({ transparent: true, shibumi: stateService.config })
    })

    function serviceFor(pluginId) {
      if (pluginId === "hancore.shibumi.state") return stateService
      if (pluginId === "hancore.shibumi.reactor") return reactorService
      if (pluginId === "omarchy.idle") return idleService
      return null
    }

    function firstPartyServiceFor(pluginId) {
      return serviceFor(pluginId)
    }

    property int configWrites: 0
    function mutateShellConfig(mutator) {
      configWrites++
      const next = JSON.parse(JSON.stringify(shellConfig))
      mutator(next)
      shellConfig = next
    }
  }

  QtObject {
    id: fakePluginRegistry

    signal pluginsChanged()
    property int enableCalls: 0
    function setEnabled(id, enabled) { enableCalls++; return true }

    property url resolverUrl: Qt.resolvedUrl("fixtures/ResolverTestWidget.qml")

    property var installedPlugins: ({
      "hancore.shibumi.control-center": { id: "hancore.shibumi.control-center" },
      "hancore.shibumi.workspaces": { id: "hancore.shibumi.workspaces" },
      "hancore.shibumi.status": { id: "hancore.shibumi.status" },
      "hancore.shibumi.memory": { id: "hancore.shibumi.memory" },
      "hancore.shibumi.cpu": { id: "hancore.shibumi.cpu" },
      "hancore.shibumi.audio": { id: "hancore.shibumi.audio" },
      "hancore.shibumi.ai": { id: "hancore.shibumi.ai" },
      "hancore.shibumi.center": { id: "hancore.shibumi.center" },
      "hancore.shibumi.media": { id: "hancore.shibumi.media" },
      "hancore.shibumi.quick-access": { id: "hancore.shibumi.quick-access" },
      "hancore.shibumi.network": { id: "hancore.shibumi.network" },
      "hancore.shibumi.battery": { id: "hancore.shibumi.battery" },
      "hancore.shibumi.brightness": { id: "hancore.shibumi.brightness" },
      "hancore.shibumi.power-profile": { id: "hancore.shibumi.power-profile" },
      "hancore.shibumi.bluetooth": { id: "hancore.shibumi.bluetooth" },
      "omarchy.notifications": {
        id: "omarchy.notifications",
        kinds: ["service"],
        entryPoints: { service: "Service.qml" }
      },
      "omarchy.clock": {
        id: "omarchy.clock",
        kinds: ["bar-widget"],
        entryPoints: { barWidget: "Clock.qml" }
      },
      "omarchy.active-window": {
        id: "omarchy.active-window",
        kinds: ["bar-widget"],
        entryPoints: { barWidget: "ActiveWindow.qml" }
      },
      "omarchy.power": {
        id: "omarchy.power",
        kinds: ["bar-widget"],
        entryPoints: { barWidget: "Power.qml" }
      },
      "omarchy.spacer": {
        id: "omarchy.spacer",
        kinds: ["bar-widget"],
        entryPoints: { barWidget: "Spacer.qml" },
        barWidget: { allowMultiple: true }
      },
      "omarchy.weather": {
        id: "omarchy.weather",
        kinds: ["bar-widget"],
        entryPoints: { barWidget: "Weather.qml" }
      },
      "example.future-clock": {
        id: "example.future-clock",
        barWidget: {
          semanticCapabilities: ["clock"],
          allowMultiple: false
        }
      },
      "example.battery": {
        id: "example.battery",
        barWidget: {
          semanticCapabilities: ["battery"],
          allowMultiple: false
        }
      },
      "example.inline-state": {
        id: "example.inline-state",
        kinds: ["bar-widget"],
        entryPoints: { barWidget: "InlineState.qml" },
        barWidget: {
          displayName: "Inline state fixture",
          allowMultiple: false
        }
      },
      "example.plain": {
        id: "example.plain",
        kinds: ["bar-widget"],
        entryPoints: { barWidget: "Plain.qml" },
        barWidget: {
          displayName: "Plain fixture",
          allowMultiple: false
        }
      }
    })

    function entryPointUrl(manifest, kind) {
      if (manifest && manifest.kinds
          && manifest.kinds.indexOf("bar-widget") < 0
          && (!manifest.entryPoints || !manifest.entryPoints.barWidget))
        return ""
      return manifest && kind === "barWidget"
        ? resolverUrl : ""
    }
  }

  QtObject {
    id: fakeBarWidgetRegistry
    property var widgets: ({})
  }

  BarPlugin.Bar {
    id: hostBar

    omarchyPath: testOmarchyPath
    shell: fakeShell
    manifest: ({ id: "hancore.shibumi.bar", kinds: ["bar"] })
    pluginRegistry: fakePluginRegistry
    barWidgetRegistry: fakeBarWidgetRegistry
    barConfig: ({
      position: "top",
      transparent: true,
      style: "shibumi",
      centerAnchor: "hancore.shibumi.center",
      layout: {
        left: [], center: [],
        right: [{
          id: "example.inline-state", bestScore: 0,
          collision: "same", shibumiModule: true
        }]
      },
      shibumi: stateService.config
    })
    outputWindowsEnabled: false
    Component.onCompleted: Array.from(resources).find(item => "instances" in item && "delegate" in item).model =
      ["A", "B"].map(name => ({name, width: 1920, height: 1080}))
  }

  Loader {
    active: hostBar.styleReady && hostBar.visualTokens !== null
    sourceComponent: active ? hostBar.activeStyle.barSurfaceComponent : null
    width: 1600
    height: 35
  }

  Timer {
    interval: 20
    repeat: true
    running: true

    onTriggered: {
      if (restoreChecks.started && !restoreChecks.done) return
      if (layoutRestoreChecks.started && !layoutRestoreChecks.done) return
      root.attempts++
      if ((!hostBar.hostReady || !hostBar.styleReady
           || !hostBar.barToggleStateLoaded
           || (root.stage < 29 && hostBar.moduleSlots.length < 16))
          && root.attempts < 100) return

      if (!hostBar.hostReady || !hostBar.styleReady
          || !hostBar.barToggleStateLoaded)
        return root.fail("bar host did not become ready")
      if (root.stage < 29 && hostBar.moduleSlots.length !== 16)
        return root.fail("expected 16 registry slots, got "
                         + hostBar.moduleSlots.length)

      if (!root.mutationAdmissionChecked) {
        root.mutationAdmissionChecked = true
        if (!root.verifyMutationAdmission())
          return root.fail("inactive Bar mutation escaped the admission guard")
        return
      }

      if (root.tooltipStage < 3) {
        if (root.tooltipStage && !hostBar.tooltipShown && root.attempts < 50) return
        if (root.tooltipStage === 0) {
          hostBar.showTooltip(restoreOwnerA, "old")
        } else if (root.tooltipStage === 1) {
          if (hostBar.tooltipTarget !== restoreOwnerA) return root.fail("old tooltip did not open")
          hostBar.showTooltip(restoreOwnerB, "next")
          hostBar.hideTooltip(restoreOwnerA)
        } else {
          if (!hostBar.tooltipShown || hostBar.tooltipTarget !== restoreOwnerB || hostBar.tooltipText !== "next")
            return root.fail("leaving the old tooltip cancelled the next one")
          hostBar.hideTooltip(restoreOwnerB)
        }
        root.tooltipStage++
        root.attempts = 0
        return
      }

      if (root.screensaverStage === 0) {
        if (hostBar.shell !== fakeShell)
          return root.fail("legacy native widget shell was replaced by a narrower adapter")
        if (hostBar.barHidden)
          return root.fail("bar started hidden without a toggle or screensaver")
        hostBar.requestPopout(fakePopout)
        idleService.screensaverStartedThisCycle = true
        root.screensaverStage = 1
        return
      }

      if (root.screensaverStage === 1) {
        if (!hostBar.screensaverPreHidden || !hostBar.barHidden)
          return root.fail("bar did not pre-hide for the screensaver cycle")
        if (fakePopout.closeCount !== 1 || hostBar.activePopout !== null)
          return root.fail("screensaver pre-hide did not dismiss the active popout")
        idleService.screensaverStartedThisCycle = false
        root.screensaverStage = 2
        return
      }

      if (root.screensaverStage === 2) {
        if (hostBar.screensaverPreHidden || hostBar.barHidden)
          return root.fail("bar did not restore after the screensaver cycle")
        hostBar.requestPopout(fakePopout)
        hostBar.barToggledOff = true
        idleService.screensaverStartedThisCycle = true
        root.screensaverStage = 3
        return
      }

      if (root.screensaverStage === 3) {
        if (fakePopout.closeCount !== 2 || hostBar.activePopout !== null)
          return root.fail("persistent bar hide did not dismiss the active popout")
        idleService.screensaverStartedThisCycle = false
        root.screensaverStage = 4
        return
      }

      if (root.screensaverStage === 4) {
        if (!hostBar.barHidden)
          return root.fail("screensaver restore overrode the persistent bar toggle")
        hostBar.barToggledOff = false
        root.screensaverStage = 5
        return
      }

      if (root.screensaverStage === 5) {
        if (hostBar.barHidden)
          return root.fail("bar toggle did not restore visibility")
        const strictLookup = hostBar.findPanelWidgetOnScreen(
          "hancore.shibumi.control-center", "DP-MISSING")
        if (strictLookup !== null)
          return root.fail("missing output restore fell back to another output")

        if (!hostBar.scheduleWidgetRestore(
              "hancore.shibumi.control-center", "bars", true,
              restoreOwnerA, "DP-A")
            || !hostBar.scheduleWidgetRestore(
              "hancore.shibumi.control-center", "bars", false,
              restoreOwnerB, "DP-B")
            || hostBar.pendingWidgetRestores.length !== 2
            || !hostBar.widgetRestorePendingForOwner(
              "hancore.shibumi.control-center", restoreOwnerA, "DP-A")
            || !hostBar.widgetRestorePendingForOwner(
              "hancore.shibumi.control-center", restoreOwnerB, "DP-B")
            || !hostBar.pendingWidgetRestores[0].needsReplacement
            || hostBar.pendingWidgetRestores[1].needsReplacement)
          return root.fail("output-local panel restores were not isolated")
        if (!hostBar.scheduleWidgetRestore(
              "hancore.shibumi.control-center", "bars-motion", false,
              restoreOwnerA, "DP-A")
            || hostBar.pendingWidgetRestores.length !== 2
            || hostBar.pendingWidgetRestores[0].page !== "bars-motion"
            || !hostBar.pendingWidgetRestores[0].needsReplacement
            || !hostBar.widgetRestorePendingForOutput(
              "hancore.shibumi.control-center", restoreOwnerB, "DP-A"))
          return root.fail("weaker lock restore downgraded V1/V2 handoff")
        if (!hostBar.cancelWidgetRestore(
              "hancore.shibumi.control-center", restoreOwnerB, "DP-B")
            || hostBar.pendingWidgetRestores.length !== 1
            || !hostBar.widgetRestorePendingForOwner(
              "hancore.shibumi.control-center", restoreOwnerA, "DP-A"))
          return root.fail("one output cancelled another output restore")
        if (!hostBar.cancelWidgetRestore(
              "hancore.shibumi.control-center", restoreOwnerA, "DP-A")
            || hostBar.pendingWidgetRestores.length !== 0)
          return root.fail("output-local panel restore did not clean up")
        root.screensaverStage = 6
      }

      if (root.screensaverStage === 6 && !restoreChecks.done) {
        restoreChecks.start()
        return
      }

      if (restoreChecks.done && !layoutRestoreChecks.done) {
        layoutRestoreChecks.start()
        return
      }

      if (root.stage === 29) {
        if (root.attempts < 3) return
        if (hostBar.v1FamilySlotBindings.G8 !== "example.family-change"
            || hostBar.layoutController.groupLocation(
              "G:example.family-change") !== null)
          return root.fail("legacy family fixture did not start in the fixed V1 slot")
        root.legacyRegistryRevisionBefore = hostBar.providerRegistryRevision
        const changed = JSON.parse(JSON.stringify(
          fakePluginRegistry.installedPlugins))
        changed["example.family-change"].barWidget.semanticCapabilities = []
        fakePluginRegistry.installedPlugins = changed
        fakePluginRegistry.pluginsChanged()
        root.stage = 30
        root.attempts = 0
        return
      }

      if (root.stage === 30) {
        if (root.attempts < 3) return
        const dynamic = hostBar.layoutController.groupLocation(
          "G:example.family-change")
        if (hostBar.providerRegistryRevision
              !== root.legacyRegistryRevisionBefore + 1
            || hostBar.v1FamilySlotBindings.G8 !== undefined
            || !dynamic || dynamic.region !== "right"
            || JSON.stringify(hostBar.layoutConfig)
              !== JSON.stringify({ left: [], center: [{
                id: "example.family-change", shibumiModule: true
              }], right: [] }))
          return root.fail("legacy metadata-only family change was not reconciled into persisted V1 order"
            + " revision=" + hostBar.providerRegistryRevision
            + "/" + root.legacyRegistryRevisionBefore
            + " binding=" + JSON.stringify(hostBar.v1FamilySlotBindings)
            + " dynamic=" + JSON.stringify(dynamic)
            + " order=" + JSON.stringify(hostBar.layoutController.v1Slots)
            + " layout=" + JSON.stringify(hostBar.layoutConfig))

        fakePluginRegistry.installedPlugins = root.legacyRegistrySavedPlugins
        stateService.config = root.legacyRegistrySavedState
        hostBar.layoutConfig = root.legacyRegistrySavedLayout
        fakeShell.shellConfig = root.legacyRegistrySavedShell
        const slots = hostBar.moduleSlots, layout = hostBar.layoutConfig
        const pending = Qt.createQmlObject('import QtQuick; QtObject { property var bar; property bool trayEmbedsSettled: false; property var shownTrayIds: [] }', root)
        pending.bar = hostBar
        hostBar.moduleSlots = [{activeItem: pending}]
        hostBar.layoutConfig = {left: [], center: [], right: [], tray: [{id: "fixture.tray"}]}
        if (hostBar.trayDrawerNoticeReady || hostBar.trayDrawerNoticeLogged) return root.fail("premature tray warning")
        pending.shownTrayIds = ["fixture.tray"]
        pending.trayEmbedsSettled = true
        hostBar.warnDeferredTrayWidgets()
        if (hostBar.trayDrawerNoticeReady || hostBar.trayDrawerNoticeLogged) return root.fail("settled tray warning")
        hostBar.moduleSlots = slots; hostBar.layoutConfig = layout
        pending.destroy()
        const providerRevision = hostBar.providerRegistryRevision
        if (!hostBar.prepareForShutdown() || !hostBar.prepareForShutdown()
            || !hostBar.shutdownPrepared || hostBar.hostReady
            || hostBar.outputWindowsEnabled)
          return root.fail("bar shutdown preparation did not settle idempotently")
        fakePluginRegistry.pluginsChanged()
        if (hostBar.providerRegistryRevision !== providerRevision)
          return root.fail("bar shutdown accepted a late registry reconciliation")

        stop()
        console.log("bar host registry smoke passed; native center:", root.splitCenter ? "centerEnd" : "center")
        Qt.exit(0)
        return
      }

      if (root.stage === 13) {
        if (root.attempts < 2) return
        root.inlineStateSlot.ensureResolvedComponent()
        root.stage = 14
        root.attempts = 0
        return
      }

      const ids = []
      for (let index = 0; index < hostBar.moduleSlots.length; index++) {
        const slot = hostBar.moduleSlots[index]
        const expectedMarker = root.stage === 3
          ? "resolver-replaced" : "resolver-owned"
        if (!slot || !slot.activeItem
            || slot.activeItem.marker !== expectedMarker) {
          if ((root.stage === 11 || root.stage === 14)
              && root.attempts < 30) return
          return root.fail("registry widget did not load at slot " + index
            + " stage=" + root.stage + " attempts=" + root.attempts
            + " slots=" + hostBar.moduleSlots.length
            + " item=" + slot.activeItem
            + " marker=" + (slot.activeItem ? slot.activeItem.marker : "null")
            + " module=" + (slot ? slot.moduleName : "null"))
        }
        ids.push(slot.moduleName)
      }

      if (root.stage === 0) {
        hostBar.run("printf ok > " + root.commandMarker)
        const items = []
        for (let index = 0; index < hostBar.moduleSlots.length; index++)
          items.push(hostBar.moduleSlots[index].activeItem)
        root.retainedItems = items
        for (let index = 0; index < hostBar.moduleSlots.length; index++) {
          if (hostBar.moduleSlots[index].moduleName === "example.inline-state") {
            root.inlineStateSlot = hostBar.moduleSlots[index]
            root.inlineStateItem = hostBar.moduleSlots[index].activeItem
          }
        }
        if (!root.inlineStateItem
            || Number(root.inlineStateItem.settings.bestScore) !== 0
            || root.inlineStateItem.settings.groupOwned !== "keep"
            || root.inlineStateItem.settings.collision !== "same")
          return root.fail("inline-state fixture did not receive initial settings"
            + " region=" + (root.inlineStateSlot
              ? root.inlineStateSlot.region : "null")
            + " settings=" + JSON.stringify(root.inlineStateItem
              ? root.inlineStateItem.settings : null))
        root.stage = 1
        root.attempts = 0
        const nextConfig = JSON.parse(JSON.stringify(stateService.config))
        nextConfig.widgets.G8 = {
          "omarchy.weather": { unit: "imperial" }
        }
        stateService.config = nextConfig
        return
      }

      if (root.stage === 1) {
        for (let index = 0; index < hostBar.moduleSlots.length; index++) {
          if (hostBar.moduleSlots[index].activeItem !== root.retainedItems[index])
            return root.fail("settings update recreated slot " + index)
        }
        const nextBarConfig = JSON.parse(JSON.stringify(hostBar.barConfig))
        nextBarConfig.layout.right[0].bestScore = 3
        nextBarConfig.layout.right[0].collision = "host-next"
        if (hostBar.inlineSettingsDelta(
              hostBar.layoutConfig, nextBarConfig.layout) === null)
          return root.fail("inline settings fixture changed layout structure")
        const splitCurrent = {left: [], centerBegin: [], center: [], centerEnd: [{id: "example.inline-state", value: 1}], right: [], tray: []}
        const splitNext = JSON.parse(JSON.stringify(splitCurrent)); splitNext.centerEnd[0].value = 2
        const splitDelta = hostBar.inlineSettingsDelta(splitCurrent, splitNext)
        if (!splitDelta || splitDelta.length !== 1 || splitDelta[0].region !== "centerEnd") return root.fail("native centerEnd inline delta was lost")
        const structuralCurrent = {
          left: [], center: [],
          right: [{ id: "example.inline-state", shibumiModule: true }]
        }
        const structuralNext = {
          left: [], center: [],
          right: [{ id: "example.inline-state", shibumiModule: false }]
        }
        if (hostBar.inlineSettingsDelta(
              structuralCurrent, structuralNext) !== null)
          return root.fail("slot-ownership change was treated as inline state")
        if (hostBar.applyInlineSettingsDelta([{
              region: "right", index: 0,
              entry: { id: "example.no-live-slot", value: 1 }
            }]) !== false)
          return root.fail("slotless inline state bypassed structural refresh")
        hostBar.barConfig = nextBarConfig
        root.stage = 11
        root.attempts = 0
        return
      }

      if (root.stage === 11) {
        let inlineSlot = null
        for (let index = 0; index < hostBar.moduleSlots.length; index++) {
          if (hostBar.moduleSlots[index].moduleName === "example.inline-state") {
            inlineSlot = hostBar.moduleSlots[index]
            break
          }
        }
        if (!inlineSlot || !inlineSlot.activeItem) {
          if (root.attempts < 30) return
          return root.fail("inline settings update removed its widget slot")
        }
        if (inlineSlot.activeItem !== root.inlineStateItem)
          return root.fail("inline settings update recreated the active widget")
        if (Number(inlineSlot.activeItem.settings.bestScore) !== 3) {
          if (root.attempts < 30) return
          return root.fail("inline settings update did not reach the active widget")
        }
        if (inlineSlot.activeItem.settings.groupOwned !== "keep"
            || inlineSlot.activeItem.settings.collision !== "same")
          return root.fail("inline settings update dropped merged group settings")
        const secondBarConfig = JSON.parse(JSON.stringify(hostBar.barConfig))
        secondBarConfig.layout.right[0].bestScore = 4
        secondBarConfig.layout.right[0].collision = "host-later"
        hostBar.barConfig = secondBarConfig
        root.stage = 15
        root.attempts = 0
        return
      }

      if (root.stage === 15) {
        if (Number(root.inlineStateSlot.activeItem.settings.bestScore) !== 4) {
          if (root.attempts < 30) return
          return root.fail("consecutive inline state write stayed stale")
        }
        if (root.inlineStateSlot.activeItem !== root.inlineStateItem)
          return root.fail("consecutive inline state write recreated the widget")
        if (root.inlineStateSlot.activeItem.settings.collision !== "same")
          return root.fail("equal-valued group override lost to host state")
        const updatedState = JSON.parse(JSON.stringify(stateService.config))
        updatedState.widgets["G:example.inline-state"].collision
          = "group-updated"
        stateService.config = updatedState
        root.stage = 16
        root.attempts = 0
        return
      }

      if (root.stage === 16) {
        if (root.inlineStateSlot.activeItem.settings.collision
              !== "group-updated") {
          if (root.attempts < 30) return
          return root.fail("group override update did not reach inline state")
        }
        const updatedState = JSON.parse(JSON.stringify(stateService.config))
        delete updatedState.widgets["G:example.inline-state"].collision
        stateService.config = updatedState
        root.stage = 17
        root.attempts = 0
        return
      }

      if (root.stage === 17) {
        if (root.inlineStateSlot.activeItem.settings.collision
              !== "host-later") {
          if (root.attempts < 30) return
          return root.fail("removed group override did not reveal host state")
        }
        root.inlineStateSlot.availableWidth += 1
        root.stage = 12
        root.attempts = 0
        return
      }

      if (root.stage === 12) {
        if (root.attempts < 2) return
        if (Number(root.inlineStateSlot.activeItem.settings.bestScore) !== 4
            || root.inlineStateSlot.activeItem.settings.groupOwned !== "keep"
            || root.inlineStateSlot.activeItem.settings.collision
              !== "host-later")
          return root.fail("property reinjection restored stale inline settings")
        root.inlineStateSlot.legacyComponent = null
        root.stage = 13
        root.attempts = 0
        return
      }

      if (root.stage === 14) {
        if (!root.inlineStateSlot.activeItem) {
          if (root.attempts < 30) return
          return root.fail("inline-state provider did not reload")
        }
        if (root.inlineStateSlot.activeItem === root.inlineStateItem)
          return root.fail("inline-state reload fixture retained the old provider")
        if (Number(root.inlineStateSlot.activeItem.settings.bestScore) !== 4
            || root.inlineStateSlot.activeItem.settings.groupOwned !== "keep"
            || root.inlineStateSlot.activeItem.settings.collision
              !== "host-later")
          return root.fail("provider reload restored stale inline settings")
        const retained = root.retainedItems.slice()
        for (let index = 0; index < hostBar.moduleSlots.length; index++) {
          if (hostBar.moduleSlots[index] === root.inlineStateSlot)
            retained[index] = root.inlineStateSlot.activeItem
        }
        root.retainedItems = retained
        root.stage = 2
        root.attempts = 0
        fakePluginRegistry.pluginsChanged()
        return
      }

      if (root.stage === 2) {
        for (let index = 0; index < hostBar.moduleSlots.length; index++) {
          if (hostBar.moduleSlots[index].activeItem !== root.retainedItems[index])
            return root.fail("unchanged registry event recreated slot " + index)
        }
        fakePluginRegistry.resolverUrl = Qt.resolvedUrl(
          "fixtures/ResolverReplacementWidget.qml")
        root.stage = 3
        root.attempts = 0
        fakePluginRegistry.pluginsChanged()
        return
      }

      for (let index = 0; index < hostBar.moduleSlots.length; index++) {
        if (hostBar.moduleSlots[index].activeItem === root.retainedItems[index])
          return root.fail("changed registry URL retained slot " + index)
      }
      if (root.attempts < 20) return
      if (ids.indexOf("hancore.shibumi.control-center") < 0
          || ids.indexOf("hancore.shibumi.workspaces") < 0
          || ids.indexOf("hancore.shibumi.bar") >= 0
          || ids.indexOf("omarchy.workspaces") >= 0)
        return root.fail("G1/G2 did not resolve to extracted plugins")

      for (const propertyName of [
        "shibumiConfig", "internalWidgetRegistry", "systemTelemetry",
        "powerService", "statusService", "pickerService", "reactorService"
      ]) {
        if (propertyName in hostBar)
          return root.fail("bar retained feature property " + propertyName)
      }

      if (hostBar.visualTokens.seal !== stateService.selectedColor)
        return root.fail("style did not consume the shared state service")

      for (const optionalId of [
        "omarchy.dropbox", "omarchy.microphone", "omarchy.active-window",
        "omarchy.keyboard-layout", "omarchy.tailscale"
      ]) {
        hostBar.layoutConfig = {
          left: [{ id: optionalId }], center: [], right: []
        }
        if (!hostBar.layoutContains(optionalId))
          return root.fail("plain optional widget was not reported as installed: "
            + optionalId)
      }
      hostBar.layoutConfig = { left: [], center: [], right: [] }

      const v1Config = JSON.parse(JSON.stringify(stateService.config))
      if (!v1Config.presentation) v1Config.presentation = {}
      v1Config.presentation.shellStyle = "shibumi"
      stateService.config = v1Config
      hostBar.layoutConfig = {
        left: [
          { id: "example.future-clock" },
          { id: "example.future-clock" }
        ],
        center: [],
        right: [
          { id: "omarchy.spacer", shibumiModule: true },
          { id: "omarchy.spacer", shibumiModule: true }
        ]
      }
      if (hostBar.unassignedLayoutEntries("left").length !== 1
          || hostBar.unassignedLayoutEntries("right").length !== 2)
        return root.fail("V1 allowMultiple ownership deduplication")
      const native = { left: [], center: [], centerEnd: [{id: 'example.plain', extra: 7}],
        right: [{id: 'omarchy.spacer'}], tray: [{id: 'example.inline-state'}] }
      const original = JSON.stringify(native)
      hostBar.layoutConfig = native
      if (!hostBar.reconcileActivePluginGroups(hostBar.v1PluginSpecs())
          || hostBar.layoutController.groupLocation('G:example.plain')?.region !== 'center'
          || hostBar.unassignedLayoutEntries('center').length || hostBar.v1PluginSpecs().length !== 1
          || !hostBar.reconcileActivePluginGroups(hostBar.v1PluginSpecs()) || JSON.stringify(native) !== original)
        return root.fail('unmarked V1 provider must get a stable local pill without a host write')
      const plain = native.centerEnd[0], inline = native.tray[0]
      const controller = hostBar.layoutController
      const observe = layout => {
        hostBar.layoutConfig = layout
        return hostBar.reconcileActivePluginGroupsAndProviders()
      }
      if (!observe(native) || !observe({left: [], center: [], right: [inline, plain]})
          || controller.groupLocation('G:example.plain')?.region !== 'right')
        return root.fail('V1 island did not follow host move')
      if (!observe({left: [], center: [], right: [plain, inline]})
          || controller.groupLocation('G:example.plain').index >= controller.groupLocation('G:example.inline-state').index)
        return root.fail('V1 native order did not follow host swap')
      if (!controller.swapGroups('G:example.plain', 'G1')
          || !observe({left: [{id: 'omarchy.spacer'}], center: [], right: [plain, inline]})
          || controller.groupLocation('G:example.plain')?.region !== 'left'
          || !controller.swapGroups('G:example.plain', 'G1'))
        return root.fail('unrelated host change undid V1 drag')
      if (!observe({left: [], center: [], right: []})) return root.fail('native cleanup')
      if (!stateService.setGroupVariantStates({
            G8: { v1: false, v2: true }
          }))
        return root.fail("provider migration setup")
      const migrationBarConfig = JSON.parse(JSON.stringify(hostBar.barConfig))
      migrationBarConfig.layout = {
        left: [],
        center: [
          { id: "example.future-clock" },
          { id: "omarchy.clock", shibumiModule: true }
        ],
        right: []
      }
      fakeShell.shellConfig.bar.layout = JSON.parse(
        JSON.stringify(migrationBarConfig.layout))
      hostBar.barConfig = migrationBarConfig
      hostBar.applyBarConfig()
      if (!hostBar.reconcileV1PluginGroups()
          || stateService.groupEnabledForVariant("G8", "v1")
          || stateService.groupEnabledForVariant("G8", "v2")
          || (fakeShell.shellConfig.bar.layout.center || []).length !== 1
          || String(fakeShell.shellConfig.bar.layout.center[0].id || "")
            !== "example.future-clock")
        return root.fail("persisted provider was not reconciled across variants")
      migrationBarConfig.layout = { left: [], center: [], right: [] }
      fakeShell.shellConfig.bar.layout = JSON.parse(
        JSON.stringify(migrationBarConfig.layout))
      hostBar.barConfig = migrationBarConfig
      hostBar.applyBarConfig()
      if (!hostBar.reconcileV1PluginGroups()
          || !hostBar.setWidgetGroupsEnabledForAllVariants(["G8"], true))
        return root.fail("provider migration cleanup")

      stateService.rejectGroupVariantStates = true
      if (hostBar.setBarWidgetInstalled("omarchy.clock", true, "right"))
        return root.fail("provider state rejection was reported as success")
      stateService.rejectGroupVariantStates = false
      const rejectedLayout = fakeShell.shellConfig.bar.layout || ({})
      if ((rejectedLayout.left || []).length !== 0
          || (rejectedLayout.center || []).length !== 0
          || (rejectedLayout.right || []).length !== 0
          || !stateService.groupEnabledForVariant("G8", "v1")
          || !stateService.groupEnabledForVariant("G8", "v2"))
        return root.fail("rejected provider install did not roll back")

      if (!removalChecks.verifyPluginCatalogRegistryIsolation()
          || !removalChecks.verifyScopedActive("example.scoped", [])
          || !removalChecks.verifyScopedActive(
            "example.scoped-provider", ["G6"])
          || !root.verifyV1FamilyCapacity() || !root.verifyV1RemovalAmbiguity()
          || !cloneChecks.run()) return
      if (!hostBar.setBarWidgetInstalled(
            "omarchy.clock", true, "right"))
        return root.fail("Add plugin did not work with the active V1 layout")
      if (!stateService.config.widgets.G8
          || stateService.config.widgets.G8.enabledV1 !== false
          || stateService.config.widgets.G8.enabledV2 !== false)
        return root.fail("V1 provider replacement did not cover V2")
      hostBar.layoutConfig = JSON.parse(JSON.stringify(fakeShell.shellConfig.bar.layout))
      const clockGroup = hostBar.layoutController.groupLocation("G8")
      if (!clockGroup || clockGroup.region !== "center"
          || hostBar.v1FamilySlotBindings.G8 !== "omarchy.clock"
          || hostBar.layoutController.groupLocation("G:omarchy.clock") !== null)
        return root.fail("V1 family replacement did not reuse G8")
      if (!hostBar.removeWidgetFamilyAlternatives("G8"))
        return root.fail("V1 family alternative removal")

      const v2Config = JSON.parse(JSON.stringify(stateService.config))
      v2Config.presentation.shellStyle = "full"
      stateService.config = v2Config
      hostBar.layoutConfig = {
        left: [],
        center: [
          { id: "omarchy.clock", shibumiModule: true },
          { id: "omarchy.clock", shibumiModule: true }
        ],
        right: [
          { id: "omarchy.spacer", shibumiModule: true },
          { id: "omarchy.spacer", shibumiModule: true }
        ]
      }
      if (hostBar.unassignedLayoutEntries("center").length !== 1
          || hostBar.unassignedLayoutEntries("right").length !== 2)
        return root.fail("V2 allowMultiple ownership deduplication")
      hostBar.layoutConfig = { left: [], center: [], right: [] }
      if (hostBar.widgetReplacementLabel("omarchy.clock")
            !== "Replaces Shibumi Center"
          || JSON.stringify(hostBar.widgetReplacementGroups("omarchy.clock"))
            !== JSON.stringify(["G8"])
          || hostBar.widgetReplacementGroup("omarchy.clock") !== "G8"
          || hostBar.widgetReplacementTarget("omarchy.clock")
            !== "Shibumi Center"
          || hostBar.widgetReplacementLabel("example.future-clock")
            !== "Replaces Shibumi Center"
          || hostBar.widgetReplacementLabel("omarchy.notifications") !== ""
          || hostBar.setBarWidgetInstalled(
            "omarchy.notifications", true, "left")
          || !hostBar.setBarWidgetInstalled(
            "omarchy.clock", true, "right")) {
        return root.fail("Add plugin did not work with the active V2 layout")
      }
      const replacedConfig = fakeShell.shellConfig.bar
      const centerEntries = (l => root.splitCenter ? ((l.center || []).length ? [] : l.centerEnd || []) : l.center || [])(replacedConfig.layout)
      if (!replacedConfig.shibumi
          || !replacedConfig.shibumi.widgets
          || !replacedConfig.shibumi.widgets.G8
          || replacedConfig.shibumi.widgets.G8.enabledV1 !== false
          || replacedConfig.shibumi.widgets.G8.enabledV2 !== false
          || centerEntries.length !== 1
          || String(centerEntries[0].id || centerEntries[0])
            !== "omarchy.clock") {
        return root.fail("Omarchy clock did not atomically replace"
          + " Shibumi Center in the center region")
      }
      if (!hostBar.removeWidgetFamilyAlternatives("G8")
          || (l => (l.center || []).concat(root.splitCenter ? l.centerEnd || [] : []))(fakeShell.shellConfig.bar.layout).length !== 0) {
        return root.fail("Shibumi Center did not remove its alternatives")
      }

      hostBar.layoutConfig = { left: [], center: [], right: [] }
      fakeShell.shellConfig.bar.layout = { left: [], center: [], right: [] }
      if (!hostBar.setBarWidgetInstalled(
            "example.inline-state", true, "left"))
        return root.fail("V2 generic third-party activation")
      hostBar.layoutConfig = JSON.parse(JSON.stringify(
        fakeShell.shellConfig.bar.layout))
      if (!hostBar.setBarWidgetInstalled(
            "example.plain", true, "left"))
        return root.fail("V2 generic third-party activation")
      hostBar.layoutConfig = JSON.parse(JSON.stringify(
        fakeShell.shellConfig.bar.layout))
      const unmarkedDynamicLayout = JSON.parse(JSON.stringify(
        fakeShell.shellConfig.bar.layout))
      const unmarkedInlineEntry = unmarkedDynamicLayout.left.find(
        function(entry) {
          return String(entry.id || "") === "example.inline-state"
        })
      if (!unmarkedInlineEntry)
        return root.fail("V2 generic unmarked settings fixture")
      delete unmarkedInlineEntry.shibumiModule
      hostBar.layoutConfig = unmarkedDynamicLayout
      fakeShell.shellConfig.bar.layout = JSON.parse(JSON.stringify(
        unmarkedDynamicLayout))
      if (!hostBar.reconcileActivePluginGroupsAndProviders()
          || !hostBar.layoutController.groupLocation(
            "G:example.inline-state"))
        return root.fail("V2 generic unmarked provider discovery")

      const driftedDynamicLayout = {
        left: [fakeShell.shellConfig.bar.layout.left[1]],
        center: [],
        right: [fakeShell.shellConfig.bar.layout.left[0]]
      }
      hostBar.layoutConfig = JSON.parse(JSON.stringify(
        driftedDynamicLayout))
      fakeShell.shellConfig.bar.layout = JSON.parse(JSON.stringify(
        driftedDynamicLayout))
      if (!hostBar.reconcileActivePluginGroupsAndProviders()
          || hostBar.layoutController.groupLocation(
            "G:example.inline-state").region !== "right")
        return root.fail("V2 generic background region reconciliation")
      hostBar.layoutConfig = JSON.parse(JSON.stringify(
        fakeShell.shellConfig.bar.layout))
      if (!hostBar.setBarWidgetInstalled(
            "example.inline-state", true, "right"))
        return root.fail("V2 generic third-party requested-region move")
      hostBar.layoutConfig = JSON.parse(JSON.stringify(
        fakeShell.shellConfig.bar.layout))
      const requestedRegionGroup = hostBar.layoutController.groupLocation(
        "G:example.inline-state")
      if (!requestedRegionGroup || requestedRegionGroup.region !== "right")
        return root.fail("V2 generic third-party requested-region state")
      if (!hostBar.setBarWidgetInstalled(
            "example.inline-state", true, "left"))
        return root.fail("V2 generic third-party region restoration")
      hostBar.layoutConfig = JSON.parse(JSON.stringify(
        fakeShell.shellConfig.bar.layout))
      if (hostBar.layoutController.groupLocation("G:example.plain").index < hostBar.layoutController.groupLocation("G:example.inline-state").index
          && !hostBar.layoutController.swapGroups("G:example.plain", "G:example.inline-state")) return root.fail("V2 explicit drag precondition")
      const dynamicV2Group = hostBar.layoutController.groupLocation(
        "G:example.inline-state")
      const secondDynamicV2Group = hostBar.layoutController.groupLocation(
        "G:example.plain")
      if (!dynamicV2Group || dynamicV2Group.region !== "left"
          || !secondDynamicV2Group || secondDynamicV2Group.region !== "left"
          || hostBar.unassignedLayoutEntries("left").length !== 0)
        return root.fail("V2 generic third-party group placement")
      const configuredDynamicLayout = JSON.parse(JSON.stringify(
        fakeShell.shellConfig.bar.layout))
      const duplicateDynamicLayout = {
        left: [
          { id: "example.plain", shibumiModule: true },
          { id: "example.plain", shibumiModule: true }
        ],
        center: [],
        right: []
      }
      hostBar.layoutConfig = duplicateDynamicLayout
      fakeShell.shellConfig.bar.layout = JSON.parse(
        JSON.stringify(duplicateDynamicLayout))
      const duplicateBefore = JSON.stringify(fakeShell.shellConfig.bar.layout)
      if (hostBar.syncV2DynamicLayout({
            left: ["G:example.plain"], center: [], right: []
          })
          || JSON.stringify(fakeShell.shellConfig.bar.layout)
            !== duplicateBefore
          || JSON.stringify(fakeShell.shellConfig.bar.layout).indexOf("null")
            >= 0) {
        return root.fail("duplicate V2 dynamic entries were not rejected")
      }
      hostBar.layoutConfig = configuredDynamicLayout
      fakeShell.shellConfig.bar.layout = JSON.parse(
        JSON.stringify(configuredDynamicLayout))
      const crossRegionDuplicateLayout = {
        left: [{ id: "example.plain", shibumiModule: true }],
        center: [],
        right: [{ id: "example.plain", shibumiModule: true }]
      }
      hostBar.layoutConfig = crossRegionDuplicateLayout
      fakeShell.shellConfig.bar.layout = JSON.parse(
        JSON.stringify(crossRegionDuplicateLayout))
      const crossRegionDuplicateBefore = JSON.stringify(
        fakeShell.shellConfig.bar.layout)
      if (hostBar.syncV2DynamicLayout({
            left: ["G:example.plain"], center: [], right: []
          })
          || JSON.stringify(fakeShell.shellConfig.bar.layout)
            !== crossRegionDuplicateBefore
          || JSON.stringify(fakeShell.shellConfig.bar.layout).indexOf("null")
            >= 0) {
        return root.fail("cross-region V2 duplicate was not rejected")
      }
      hostBar.layoutConfig = configuredDynamicLayout
      fakeShell.shellConfig.bar.layout = JSON.parse(
        JSON.stringify(configuredDynamicLayout))
      const inlineEntry = configuredDynamicLayout.left.find(function(entry) {
        return String(entry.id || "") === "example.inline-state"
      })
      if (!inlineEntry) return root.fail("V2 generic settings fixture")
      inlineEntry.bestScore = 41
      inlineEntry.collision = "persisted"
      hostBar.layoutConfig = configuredDynamicLayout
      fakeShell.shellConfig.bar.layout = JSON.parse(JSON.stringify(
        configuredDynamicLayout))
      if (!hostBar.layoutController.moveGroupToSlot(
            "G:example.plain", "left", dynamicV2Group.index))
        return root.fail("V2 generic third-party same-region reorder")
      const reorderedEntries = fakeShell.shellConfig.bar.layout.left || []
      if (reorderedEntries.length !== 2
          || String(reorderedEntries[0].id || "")
            !== "example.plain"
          || String(reorderedEntries[1].id || "")
            !== "example.inline-state"
          || reorderedEntries[1].bestScore !== 41
          || reorderedEntries[1].collision !== "persisted")
        return root.fail("V2 generic third-party same-region persistence")
      if (!hostBar.layoutController.moveGroupToSlot(
            "G:example.inline-state", "center", 0))
        return root.fail("V2 generic third-party cross-region move")
      const movedDynamicV2Group = hostBar.layoutController.groupLocation("G:example.inline-state")
      const movedDynamicEntries = (l => root.splitCenter ? ((l.center || []).length ? [] : l.centerEnd || []) : l.center || [])(fakeShell.shellConfig.bar.layout)
      if (!movedDynamicV2Group || movedDynamicV2Group.region !== "center"
          || movedDynamicEntries.length !== 1
          || String(movedDynamicEntries[0].id || "")
            !== "example.inline-state"
          || hostBar.unassignedLayoutEntries("left").length !== 0
          || hostBar.unassignedLayoutEntries("center").length !== 0)
        return root.fail("V2 generic third-party persisted move")
      hostBar.layoutConfig = JSON.parse(JSON.stringify(
        fakeShell.shellConfig.bar.layout))
      if (!hostBar.setBarWidgetInstalled(
            "example.inline-state", false, "center")
          || hostBar.layoutController.groupLocation(
            "G:example.inline-state") !== null
          || (l => (l.center || []).concat(root.splitCenter ? l.centerEnd || [] : []))(fakeShell.shellConfig.bar.layout).length !== 0)
        return root.fail("V2 generic third-party removal")
      hostBar.layoutConfig = JSON.parse(JSON.stringify(
        fakeShell.shellConfig.bar.layout))
      if (!hostBar.setBarWidgetInstalled(
            "example.plain", false, "left")
          || hostBar.layoutController.groupLocation(
            "G:example.plain") !== null)
        return root.fail("V2 generic third-party removal")

      const v2Styles = ["full", "fit", "dock", "notch"]
      for (let styleIndex = 0; styleIndex < v2Styles.length; styleIndex++) {
        const styleState = JSON.parse(JSON.stringify(stateService.config))
        styleState.presentation.shellStyle = v2Styles[styleIndex]
        stateService.config = styleState
        hostBar.layoutConfig = { left: [], center: [], right: [] }
        fakeShell.shellConfig.bar.layout = {
          left: [], center: [], right: []
        }
        if (!hostBar.layoutController.v2Mode
            || !hostBar.setBarWidgetInstalled(
              "example.plain", true, "left"))
          return root.fail("V2 generic lifecycle style "
            + v2Styles[styleIndex])
        hostBar.layoutConfig = JSON.parse(JSON.stringify(
          fakeShell.shellConfig.bar.layout))
        if (!hostBar.layoutController.groupLocation(
              "G:example.plain"))
          return root.fail("V2 generic placement style "
            + v2Styles[styleIndex])
        if (!hostBar.setBarWidgetInstalled(
              "example.plain", false, "left"))
          return root.fail("V2 generic removal style "
            + v2Styles[styleIndex])
        hostBar.layoutConfig = JSON.parse(JSON.stringify(
          fakeShell.shellConfig.bar.layout))
      }

      const complementaryLayout = {
        left: [],
        center: [
          { id: "omarchy.clock", shibumiModule: true },
          { id: "omarchy.weather", shibumiModule: true }
        ],
        right: []
      }
      hostBar.layoutConfig = complementaryLayout
      fakeShell.shellConfig.bar.layout = JSON.parse(
        JSON.stringify(complementaryLayout))
      if (JSON.stringify(hostBar.conflictingLayoutProviderIds(
            "example.future-clock"))
            !== JSON.stringify(["example.future-clock", "omarchy.clock"])
          || !hostBar.setBarWidgetInstalled(
            "example.future-clock", true, "center"))
        return root.fail("same-capability provider replacement")
      const complementaryEntries = (l => root.splitCenter ? ((l.center || []).length === 1 && (l.centerEnd || []).length === 1 ? l.center.concat(l.centerEnd) : []) : l.center)(fakeShell.shellConfig.bar.layout)
      if (complementaryEntries.length !== 2
          || String(complementaryEntries[0].id || complementaryEntries[0])
            !== "omarchy.weather"
          || String(complementaryEntries[1].id || complementaryEntries[1])
            !== "example.future-clock")
        return root.fail("complementary provider was removed with clock")
      hostBar.layoutConfig = JSON.parse(JSON.stringify(
        fakeShell.shellConfig.bar.layout))
      if (!hostBar.removeBarWidgetAndRestoreFamilies(
            "omarchy.weather", ["G8"])
          || (l => root.splitCenter ? ((l.center || []).length ? [] : l.centerEnd || []) : l.center || [])(fakeShell.shellConfig.bar.layout).length !== 1
          || String(fakeShell.shellConfig.bar.layout[root.splitCenter ? "centerEnd" : "center"][0].id || "") !== "example.future-clock"
          || stateService.groupEnabledForVariant("G8", "v1")
          || stateService.groupEnabledForVariant("G8", "v2"))
        return root.fail("remaining provider lost family ownership")
      hostBar.layoutConfig = JSON.parse(JSON.stringify(
        fakeShell.shellConfig.bar.layout))
      stateService.rejectGroupVariantStates = true
      if (hostBar.restoreWidgetFamilyProviderStates({
            G8: { v1: true, v2: false }
          }))
        return root.fail("rejected provider restore was reported as success")
      stateService.rejectGroupVariantStates = false
      if ((l => root.splitCenter ? ((l.center || []).length ? [] : l.centerEnd || []) : l.center || [])(fakeShell.shellConfig.bar.layout).length !== 1
          || stateService.groupEnabledForVariant("G8", "v1")
          || stateService.groupEnabledForVariant("G8", "v2"))
        return root.fail("rejected provider restore did not roll back")
      if (!hostBar.restoreWidgetFamilyProviderStates({
            G8: { v1: true, v2: false }
          })
          || (l => (l.center || []).concat(root.splitCenter ? l.centerEnd || [] : []))(fakeShell.shellConfig.bar.layout).length !== 0
          || !stateService.groupEnabledForVariant("G8", "v1")
          || stateService.groupEnabledForVariant("G8", "v2"))
        return root.fail("exact cross-variant provider restore")
      hostBar.layoutConfig = { left: [], center: [], right: [] }

      if (JSON.stringify(hostBar.widgetReplacementGroups("omarchy.power"))
            !== JSON.stringify(["G12", "G14"])
          || hostBar.widgetReplacementTarget("omarchy.power")
            !== "Shibumi Battery and Shibumi Power Profile"
          || hostBar.widgetReplacementLabel("omarchy.power")
            !== "Replaces Shibumi Battery and Shibumi Power Profile"
          || !hostBar.setBarWidgetInstalled("omarchy.power", true, "right"))
        return root.fail("Power multi-provider replacement contract")
      const powerWidgets = stateService.config.widgets
      if (!powerWidgets.G12 || !powerWidgets.G14
          || powerWidgets.G12.enabledV1 !== false
          || powerWidgets.G12.enabledV2 !== false
          || powerWidgets.G14.enabledV1 !== false
          || powerWidgets.G14.enabledV2 !== false)
        return root.fail("Power did not replace both groups in V1 and V2")
      hostBar.layoutConfig = JSON.parse(JSON.stringify(
        fakeShell.shellConfig.bar.layout))
      if (!hostBar.restoreWidgetFamilyProviders(["G12"])
          || (fakeShell.shellConfig.bar.layout.right || []).length !== 0
          || !stateService.groupEnabledForVariant("G12", "v1")
          || !stateService.groupEnabledForVariant("G12", "v2")
          || !stateService.groupEnabledForVariant("G14", "v1")
          || !stateService.groupEnabledForVariant("G14", "v2"))
        return root.fail("native G12 selection orphaned G14")
      hostBar.layoutConfig = { left: [], center: [], right: [] }
      if (!hostBar.setBarWidgetInstalled("omarchy.power", true, "right"))
        return root.fail("Power reinstall before G14 restore")
      hostBar.layoutConfig = JSON.parse(JSON.stringify(
        fakeShell.shellConfig.bar.layout))
      if (!hostBar.restoreWidgetFamilyProviders(["G14"])
          || (fakeShell.shellConfig.bar.layout.right || []).length !== 0
          || !stateService.groupEnabledForVariant("G12", "v1")
          || !stateService.groupEnabledForVariant("G12", "v2")
          || !stateService.groupEnabledForVariant("G14", "v1")
          || !stateService.groupEnabledForVariant("G14", "v2"))
        return root.fail("native G14 selection orphaned G12")
      hostBar.layoutConfig = { left: [], center: [], right: [] }
      if (!hostBar.setBarWidgetInstalled("omarchy.power", true, "right"))
        return root.fail("Power reinstall before partial replacement")
      hostBar.layoutConfig = JSON.parse(JSON.stringify(
        fakeShell.shellConfig.bar.layout))
      if (!hostBar.setBarWidgetInstalled(
            "example.battery", true, "right"))
        return root.fail("Battery provider did not replace Power")
      const batteryEntries = fakeShell.shellConfig.bar.layout.right || []
      if (batteryEntries.length !== 1
          || String(batteryEntries[0].id || batteryEntries[0])
            !== "example.battery"
          || stateService.groupEnabledForVariant("G12", "v1")
          || stateService.groupEnabledForVariant("G12", "v2")
          || !stateService.groupEnabledForVariant("G14", "v1")
          || !stateService.groupEnabledForVariant("G14", "v2"))
        return root.fail("displaced Power left G14 without a provider")
      hostBar.layoutConfig = JSON.parse(JSON.stringify(
        fakeShell.shellConfig.bar.layout))
      if (!hostBar.removeBarWidgetAndRestoreFamilies(
            "example.battery", ["G12"])
          || (fakeShell.shellConfig.bar.layout.right || []).length !== 0
          || !stateService.groupEnabledForVariant("G12", "v1")
          || !stateService.groupEnabledForVariant("G12", "v2")
          || !stateService.groupEnabledForVariant("G14", "v1")
          || !stateService.groupEnabledForVariant("G14", "v2"))
        return root.fail("Battery removal did not restore unowned providers")
      hostBar.layoutConfig = { left: [], center: [], right: [] }
      if (!stateService.setGroupVariantStates({
            G14: { v1: false, v2: false }
          })
          || !hostBar.setBarWidgetInstalled(
            "example.battery", true, "right"))
        return root.fail("provider snapshot setup")
      hostBar.layoutConfig = JSON.parse(JSON.stringify(
        fakeShell.shellConfig.bar.layout))
      const providerSnapshot = hostBar.providerLayoutSnapshot(["G12", "G14"])
      if (!providerSnapshot
          || !hostBar.setBarWidgetInstalled("omarchy.power", true, "right"))
        return root.fail("multi-capability provider snapshot activation")
      hostBar.layoutConfig = JSON.parse(JSON.stringify(
        fakeShell.shellConfig.bar.layout))
      if (!hostBar.restoreProviderLayoutSnapshot(providerSnapshot)
          || (fakeShell.shellConfig.bar.layout.right || []).length !== 1
          || String(fakeShell.shellConfig.bar.layout.right[0].id || "")
            !== "example.battery"
          || stateService.groupEnabledForVariant("G12", "v1")
          || stateService.groupEnabledForVariant("G12", "v2")
          || stateService.groupEnabledForVariant("G14", "v1")
          || stateService.groupEnabledForVariant("G14", "v2"))
        return root.fail("provider snapshot did not restore exact state")
      hostBar.layoutConfig = JSON.parse(JSON.stringify(
        fakeShell.shellConfig.bar.layout))
      if (!hostBar.removeBarWidgetAndRestoreFamilies(
            "example.battery", ["G12"])
          || !hostBar.setWidgetGroupsEnabledForAllVariants(
            ["G12", "G14"], true))
        return root.fail("provider snapshot cleanup")
      hostBar.layoutConfig = { left: [], center: [], right: [] }

      if (hostBar.setWidgetAppearance(
            "G1", "widgetPadding", '"roomy"') !== "variant-required"
          || hostBar.setWidgetAppearanceForVariant(
            "G1", "bad", "widgetPadding", '"roomy"') !== "invalid-variant"
          || hostBar.setWidgetAppearanceForVariant(
            "G1", "v2", "notAnAppearanceKey", "true") !== "invalid-key"
          || hostBar.setWidgetAppearanceForVariant(
            "G1", "v2", "widgetPadding", '"roomy"') !== "ok") {
        return root.fail("variant appearance IPC result contract")
      }
      const appearanceConfig = stateService.config.widgets.G1
      if (appearanceConfig.widgetPadding !== undefined
          || !appearanceConfig.appearance
          || !appearanceConfig.appearance.v2
          || appearanceConfig.appearance.v2.widgetPadding !== "roomy"
          || appearanceConfig.appearance.v1 !== undefined) {
        return root.fail("variant appearance IPC state isolation")
      }
      if (hostBar.setWidgetAppearance(
            "G1", "separator", "true") !== "ok"
          || stateService.config.widgets.G1.separator !== true) {
        return root.fail("shared appearance IPC compatibility")
      }
      if (!hostBar.toggleGroupSeparator("G1")
          || stateService.separatorToggleCount !== 1
          || stateService.config.widgets.G1.separator !== false)
        return root.fail("unprotected V2 separator route")
      const protectedLayout = JSON.parse(JSON.stringify(stateService.config))
      protectedLayout.layoutProtection = { v1: false, v2: true }
      stateService.config = protectedLayout
      if (!hostBar.layoutController.activeLayoutProtected
          || hostBar.toggleGroupSeparator("G1")
          || stateService.separatorToggleCount !== 1
          || !hostBar.toggleGroupSeparator("G1", true)
          || stateService.separatorToggleCount !== 2
          || stateService.config.widgets.G1.separator !== true)
        return root.fail("protected V2 separator edit override")

      hostBar.requestPopout(outputAFirst, "DP-1")
      hostBar.requestPopout(outputBFirst, "HDMI-A-1")
      if (outputAFirst.closeCount !== 0
          || outputBFirst.closeCount !== 0
          || hostBar.activePopoutForScreen("DP-1") !== outputAFirst
          || hostBar.activePopoutForScreen("HDMI-A-1") !== outputBFirst) {
        return root.fail("opening another output closed an unrelated popout")
      }
      hostBar.requestPopout(outputASecond, "DP-1")
      if (outputAFirst.closeCount !== 1
          || outputBFirst.closeCount !== 0
          || hostBar.activePopoutForScreen("DP-1") !== outputASecond
          || hostBar.activePopoutForScreen("HDMI-A-1") !== outputBFirst) {
        return root.fail("same-output sibling replacement was not isolated")
      }
      hostBar.releasePopoutsForScreen("DP-1")
      if (outputASecond.closeCount !== 1
          || hostBar.activePopoutForScreen("DP-1") !== null
          || hostBar.activePopoutForScreen("HDMI-A-1") !== outputBFirst) {
        return root.fail("output removal retained or cross-closed popout owners")
      }
      hostBar.releasePopoutsForScreen("HDMI-A-1")

      hostBar.requestPopout(firstConnectedPanelOwner, "DP-1")
      if (!hostBar.publishConnectedPanel(
            firstConnectedPanelOwner, "DP-1", 240, 1)) {
        return root.fail("first output connection was not published")
      }
      hostBar.requestPopout(secondConnectedPanelOwner, "HDMI-A-1")
      if (!hostBar.publishConnectedPanel(
            secondConnectedPanelOwner, "HDMI-A-1", 620, 1)
          || hostBar.connectedPanelForScreen("DP-1").owner
            !== firstConnectedPanelOwner
          || hostBar.connectedPanelForScreen("HDMI-A-1").owner
            !== secondConnectedPanelOwner
          || !hostBar.clearConnectedPanel(firstConnectedPanelOwner)
          || hostBar.connectedPanelForScreen("DP-1").owner !== null
          || hostBar.connectedPanelForScreen("HDMI-A-1").owner
            !== secondConnectedPanelOwner
          || !hostBar.clearConnectedPanel(secondConnectedPanelOwner)) {
        return root.fail("connected panel geometry was not output-local")
      }
      hostBar.releasePopoutsForScreen("DP-1")
      hostBar.releasePopoutsForScreen("HDMI-A-1")

      hostBar.requestPopout(firstConnectedPanelOwner, "DP-1")
      if (!hostBar.publishConnectedPanel(
            firstConnectedPanelOwner, "DP-1", 240, 1)) {
        return root.fail("first connected panel owner was not published")
      }
      hostBar.requestPopout(secondConnectedPanelOwner, "DP-1")
      if (!hostBar.publishConnectedPanel(
            secondConnectedPanelOwner, "DP-1", 620, 1)
          || hostBar.publishConnectedPanel(
            firstConnectedPanelOwner, "DP-1", 250, 1)
          || hostBar.clearConnectedPanel(firstConnectedPanelOwner)
          || hostBar.connectedPanelOwner !== secondConnectedPanelOwner
          || hostBar.connectedPanelX !== 620
          || !hostBar.clearConnectedPanel(secondConnectedPanelOwner)) {
        return root.fail("closing panel owner overwrote the active border seam")
      }

      if (!root.verifyTransparencyContract())
        return root.fail("transparency contract did not settle opaque")

      root.legacyRegistrySavedState = JSON.parse(JSON.stringify(
        stateService.config))
      root.legacyRegistrySavedLayout = hostBar.currentLayoutSnapshot()
      root.legacyRegistrySavedShell = JSON.parse(JSON.stringify(
        fakeShell.shellConfig))
      root.legacyRegistrySavedPlugins = fakePluginRegistry.installedPlugins
      const legacyState = JSON.parse(JSON.stringify(stateService.config))
      legacyState.presentation.shellStyle = "shibumi"
      legacyState.order = LayoutModel.defaultOrder()
      legacyState.splits = LayoutModel.defaultSplits()
      stateService.config = legacyState
      const familyPlugins = JSON.parse(JSON.stringify(
        fakePluginRegistry.installedPlugins))
      familyPlugins["example.family-change"] = {
        id: "example.family-change",
        kinds: ["bar-widget"],
        entryPoints: { barWidget: "Fixture.qml" },
        barWidget: {
          allowMultiple: false,
          semanticCapabilities: ["clock"]
        }
      }
      fakePluginRegistry.installedPlugins = familyPlugins
      const familyLayout = { left: [], center: [{
        id: "example.family-change", shibumiModule: true
      }], right: [] }
      hostBar.layoutConfig = familyLayout
      fakeShell.shellConfig.bar.layout = JSON.parse(JSON.stringify(
        familyLayout))
      root.stage = 29
      root.attempts = 0
    }
  }
}
