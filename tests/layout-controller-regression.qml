import QtQuick
import "../hancore.shibumi.bar/core" as Core
import "../hancore.shibumi.bar/styles/light" as Light
import "../hancore.shibumi.bar/styles/light/Paper.js" as Paper
import "../hancore.shibumi.bar/core/V2LayoutModel.js" as V2LayoutModel
import "../hancore.shibumi.state/ShibumiConfig.js" as ShibumiConfig

Window {
  id: root

  property bool started: false
  onFrameSwapped: {
    if (!started) {
      started = true
      Qt.callLater(run)
    }
  }
  Light.SignTokens { id: marks; palette: null }
  property int writes: 0
  visible: true
  width: 320
  height: 80

  function fail(message) {
    console.error("layout-controller-regression:", message)
    Qt.exit(1)
    throw new Error(message)
  }

  function same(left, right) {
    return JSON.stringify(left) === JSON.stringify(right)
  }

  QtObject {
    id: fakeStateService
    property var config: ShibumiConfig.defaultConfig()
    property bool writePending: false
    property bool rejectWrites: false
    property bool holdWrites: false
    property var heldConfig: null

    function setLayout(order, splits) {
      if (rejectWrites) return false
      const next = ShibumiConfig.normalize(config)
      next.order = ShibumiConfig.normalizedOrder(order)
      next.v1SlotRoles = next.order
        ? ShibumiConfig.slotRolesForOrder(next.order) : null
      next.splits = next.order
        ? ShibumiConfig.normalizedSplits(splits, next.order) : null
      if (!next.order || !next.splits || root.same(config, next)) return false
      if (holdWrites) {
        heldConfig = ShibumiConfig.normalize(next)
        writePending = true
        return true
      }
      config = ShibumiConfig.normalize(next)
      root.writes++
      return true
    }

    function settleHeld(confirm) {
      if (!heldConfig) return false
      if (confirm === true) {
        config = heldConfig
        root.writes++
      }
      heldConfig = null
      writePending = false
      return true
    }

    function resetLayout() {
      return setLayout(ShibumiConfig.defaultOrder(), ShibumiConfig.defaultSplits())
    }

    function setLayoutFamilyTransition(patch) {
      const side = ShibumiConfig.normalizedV3Layout(patch.v3Layout, false)
      if (!side || Object.keys(patch).length !== 1) return false
      config = Object.assign({}, config, {v3Layout: side})
      root.writes++
      return true
    }

    function setV2Layout(value) {
      if (rejectWrites) return false
      const normalized = ShibumiConfig.normalizedV2Layout(value)
      if (!normalized
          || root.same(config.v2Layout, normalized)) return false
      const next = ShibumiConfig.normalize(config)
      next.v2Layout = normalized
      config = ShibumiConfig.normalize(next)
      root.writes++
      return true
    }

    function resetV2Layout() {
      const next = ShibumiConfig.normalize(config)
      next.v2Layout = ShibumiConfig.defaultV2Layout()
      next.v2Boundaries = ShibumiConfig.defaultV2Boundaries()
      config = ShibumiConfig.normalize(next)
      root.writes++
      return true
    }

    function toggleV2Boundary(indexValue) {
      const index = Number(indexValue)
      if (!Number.isInteger(index) || index < 0 || index > 1) return false
      const next = ShibumiConfig.normalize(config)
      next.v2Boundaries[index] = next.v2Boundaries[index] !== true
      config = ShibumiConfig.normalize(next)
      root.writes++
      return true
    }
  }

  QtObject {
    id: fakeBar
    property bool mutationAdmissionReady: true
    property bool layoutTransitionBusy: false
    property bool layoutTransitionsSupported: false
    property bool legacyLayoutMutationAllowed: true
    property int transitionRequests: 0

    function requestV2LayoutTransition(patch) {
      transitionRequests++
      return fakeStateService.setV2Layout(patch.v2Layout)
    }
  }

  QtObject {
    id: replacementStateService
    property var config: ShibumiConfig.defaultConfig()
    property bool writePending: false
    function setLayout(_order, _splits) { return false }
    function setV2Layout(_layout) { return false }
  }

  Core.LayoutController {
    id: controller
    bar: fakeBar
    stateService: fakeStateService
  }

  Core.LayoutController {
    id: orphanController
  }

  Core.DragSession {
    id: firstScreen
    screenName: "DP-1"
    layoutController: controller
  }

  Item {
    id: firstTarget
    x: 10
    y: 10
    width: 60
    height: 30
  }

  Item {
    id: secondTarget
    x: 100
    y: 10
    width: 70
    height: 30
  }

  Core.DragSession {
    id: orphanSession
    screenName: "HDMI-A-1"
  }

  Core.DragSession {
    id: secondScreen
    screenName: "eDP-1"
    layoutController: controller
  }

  function run() {
    if (controller.groupLocation("G8").region !== "center"
        || controller.splitEnabled("left", 0)
        || controller.swapGroups("G1", "G1")
        || controller.setAllSplits(false) || controller.resetLayout()
        || orphanController.swapGroups("G1", "G15")
        || orphanSession.begin("G1")
        || root.writes !== 0)
      fail("initial/no-op controller contract")

    if (!firstScreen.registerTarget("G3", firstTarget)
        || !firstScreen.registerTarget("G4", secondTarget)
        || firstScreen.registerTarget("G99", secondTarget)
        || firstScreen.targets.length !== 2
        || (firstScreen.targetAt(20, 20) || {}).groupId !== "G3"
        || (firstScreen.targetAt(120, 20) || {}).groupId !== "G4"
        || firstScreen.targetAt(250, 20) !== null)
      fail("per-output target registry")
    if (!firstScreen.setEditing(true) || firstScreen.setEditing(true)
        || !firstScreen.begin("G3", firstTarget, 20, 20)
        || firstScreen.sourceItem !== firstTarget
        || firstScreen.ghostWidth !== firstTarget.width
        || !firstScreen.move(120, 20)
        || firstScreen.targetGroupId !== "G4"
        || secondScreen.targets.length !== 0)
      fail("geometry-based drag target discovery")
    if (!firstScreen.setEditing(false) || firstScreen.active
        || firstScreen.sourceItem !== null || firstScreen.editing)
      fail("leaving edit mode cancels transient drag state")
    if (!firstScreen.unregisterTarget(secondTarget)
        || firstScreen.unregisterTarget(secondTarget)
        || firstScreen.targets.length !== 1
        || firstScreen.targetAt(120, 20) !== null)
      fail("target unregister lifecycle")

    if (!firstScreen.begin("G3", firstTarget, 20, 20)
        || firstScreen.drop() || firstScreen.active || !firstScreen.returning
        || firstScreen.ghostX !== firstScreen.ghostHomeX
        || firstScreen.ghostY !== firstScreen.ghostHomeY
        || !firstScreen.finishReturn() || firstScreen.returning
        || firstScreen.sourceItem !== null)
      fail("invalid drop return lifecycle")

    if (!firstScreen.begin("G1", firstTarget, 20, 20)
        || !firstScreen.updateTarget({ groupId: "G15" })
        || secondScreen.active || firstScreen.screenName !== "DP-1")
      fail("first output drag state")
    if (!secondScreen.begin("G2", secondTarget, 120, 20)
        || !secondScreen.updateTarget({ groupId: "G14" })
        || !firstScreen.active || firstScreen.targetGroupId !== "G15")
      fail("per-output drag isolation")
    if (!firstScreen.drop() || firstScreen.active
        || controller.order.left[0] !== "G15"
        || controller.order.right[6] !== "G1")
      fail("first output cross-region drop")
    if (!secondScreen.drop() || secondScreen.active
        || controller.groupLocation("G2").region !== "right"
        || controller.groupLocation("G2").index !== 3
        || controller.groupLocation("G14").region !== "left"
        || controller.groupLocation("G14").index !== 1)
      fail("second output drop after shared mutation")

    if (!firstScreen.begin("G3", firstTarget, 20, 20)
        || firstScreen.updateTarget({ groupId: "G3" })
        || firstScreen.updateTarget({ groupId: "G99" }) || firstScreen.drop())
      fail("invalid drag target handling")
    firstScreen.cancel()

    let protectedState = ShibumiConfig.normalize(fakeStateService.config)
    protectedState.layoutProtection.v1 = true
    fakeStateService.config = ShibumiConfig.normalize(protectedState)
    if (!controller.activeLayoutProtected
        || controller.interactiveMutationAllowed(false)
        || !controller.interactiveMutationAllowed(true)
        || controller.setAllSplits(true) || controller.resetLayout()
        || controller.toggleSplit("left", 0)
        || !controller.toggleSplit("left", 0, true)
        || !controller.toggleSplit("left", 0, true))
      fail("protected V1 split mutation bypassed edit mode")
    protectedState = ShibumiConfig.normalize(fakeStateService.config)
    protectedState.layoutProtection.v1 = false
    fakeStateService.config = ShibumiConfig.normalize(protectedState)

    if (!controller.toggleSplit("left", 0)
        || !controller.splitEnabled("left", 0)
        || controller.toggleSplit("left", 6))
      fail("persisted split mutation")
    if (!controller.setAllSplits(true)
        || !controller.splits.boundaries.every(Boolean)
        || controller.setAllSplits(true))
      fail("split-all no-op contract")
    if (!controller.resetLayout()
        || !same(controller.order, ShibumiConfig.defaultOrder())
        || !same(controller.splits, ShibumiConfig.defaultSplits())
        || controller.resetLayout())
      fail("layout reset contract")

    if (!controller.addV1Slot("left")
        || !controller.addV1Slot("left")
        || controller.addV1Slot("left")
        || controller.addV1Slot("unknown")
        || controller.v1Slots.left.length !== 9
        || controller.splits.left.length !== 8
        || controller.baseV1SlotCount("left") !== 7
        || controller.maxV1SlotCount("left") !== 9
        || !controller.isExtraV1Slot("left", 8)
        || controller.isExtraV1Slot("left", 6))
      fail("V1 slot capacity controller contract")
    if (!controller.moveGroupToSlot("G1", "left", 8)
        || controller.v1Slots.left[0] !== ""
        || controller.v1Slots.left[8] !== "G1"
        || controller.removeV1SlotAt("left", 8)
        || !controller.removeV1SlotAt("left", 7)
        || controller.v1Slots.left.length !== 8
        || controller.v1Slots.left[7] !== "G1"
        || !controller.moveGroupToSlot("G1", "left", 0)
        || !controller.removeV1Slot("left")
        || !same(controller.order, ShibumiConfig.defaultOrder())
        || !same(controller.splits, ShibumiConfig.defaultSplits()))
      fail("V1 empty-slot swap/remove transaction")
    if (root.writes !== 13)
      fail("unexpected persistence count " + root.writes)

    if (!controller.reconcileV1PluginGroups([
          { pluginId: "custom.right", region: "right" },
          { pluginId: "custom.left", region: "left" }
        ])
        || controller.groupLocation("G:custom.left").region !== "left"
        || controller.groupLocation("G:custom.right").region !== "right"
        || !controller.reconcileV1PluginGroups([
          { pluginId: "custom.left", region: "left" },
          { pluginId: "custom.right", region: "right" }
        ])
        || !controller.moveGroupToSlot("G:custom.left", "left", 0)
        || root.writes !== 15 || !controller.reconcileV1PluginGroups([
          { pluginId: "custom.right", region: "right" }
        ])
        || root.writes !== 16 || controller.v1Slots.left[0] !== ""
        || controller.groupLocation("G:custom.left") !== null
        || controller.groupLocation("G1").region !== "left"
        || controller.groupLocation("G1").index !== 7
        || !controller.reconcileV1PluginGroups([])
        || root.writes !== 17 || !controller.moveGroupToSlot("G1", "left", 0)
        || root.writes !== 18 || !controller.removeV1Slot("left")
        || !same(controller.order, ShibumiConfig.defaultOrder())
        || !same(controller.splits, ShibumiConfig.defaultSplits())
        || root.writes !== 19)
      fail("V1 plugin-group lifecycle transaction")

    const restoreOrder = controller.currentV1Order()
    const restoreSplits = controller.currentV1Splits(restoreOrder)
    const writesBeforeRestore = root.writes
    if (!controller.restoreV1Layout(restoreOrder, restoreSplits)
        || controller.restoreV1Layout({ left: [], center: [], right: [] }, restoreSplits)
        || controller.restoreV1Layout(restoreOrder, { left: [], right: [], boundaries: [] })
        || root.writes !== writesBeforeRestore
        || !controller.swapGroups("G1", "G6")
        || !controller.restoreV1Layout(restoreOrder, restoreSplits)
        || !same(controller.order, restoreOrder)
        || !same(controller.splits, restoreSplits))
      fail("V1 exact rollback validation/idempotence")

    const bASpecs = [{ pluginId: "custom.v2-to-v1", region: "right" }]
    if (!controller.reconcileV1PluginGroups(bASpecs)
        || controller.groupLocation("G:custom.v2-to-v1").region !== "right"
        || !controller.reconcileV1PluginGroups([])
        || controller.groupLocation("G:custom.v2-to-v1") !== null)
      fail("B(a) controller placement did not settle with free V1 capacity")

    const mixedSpecs = [
      { pluginId: "custom.a", region: "left" },
      { pluginId: "custom.b", region: "left" },
      { pluginId: "custom.c", region: "left" },
      { pluginId: "custom.d", region: "left" },
      { pluginId: "custom.e", region: "left" }
    ]
    const beforeCapacity = ShibumiConfig.normalize(fakeStateService.config)
    const writesBeforeCapacity = root.writes
    if (controller.reconcileV1PluginGroups(mixedSpecs)
        || !same(fakeStateService.config, beforeCapacity)
        || root.writes !== writesBeforeCapacity)
      fail("strict legacy reconciliation accepted a partial V1 plan")
    if (!same(controller.unplacedPluginIdsFor(mixedSpecs),
          mixedSpecs.map(spec => spec.pluginId)))
      fail("V1 capacity did not derive from the confirmed order")

    fakeBar.layoutTransitionBusy = true
    if (controller.reconcileV1PluginGroups(mixedSpecs, true)
        || !same(controller.unplacedPluginIdsFor(mixedSpecs),
          mixedSpecs.map(spec => spec.pluginId)))
      fail("busy V1 reconciliation changed confirmed capacity truth")
    fakeBar.layoutTransitionBusy = false
    fakeStateService.rejectWrites = true
    if (controller.reconcileV1PluginGroups(mixedSpecs, true)
        || !same(controller.unplacedPluginIdsFor(mixedSpecs),
          mixedSpecs.map(spec => spec.pluginId)))
      fail("rejected V1 reconciliation changed confirmed capacity truth")
    fakeStateService.rejectWrites = false
    fakeStateService.holdWrites = true
    if (!controller.reconcileV1PluginGroups(mixedSpecs, true)
        || !fakeStateService.writePending
        || !same(controller.unplacedPluginIdsFor(mixedSpecs),
          mixedSpecs.map(spec => spec.pluginId)))
      fail("queued V1 plan replaced confirmed capacity truth")
    fakeStateService.holdWrites = false
    if (!fakeStateService.settleHeld(true)
        || !same(controller.unplacedPluginIdsFor(mixedSpecs), ["custom.e"])
        || !controller.groupLocation("G:custom.a"))
      fail("confirmed mixed V1 plan did not derive its capacity remainder")
    const confirmedPartial = ShibumiConfig.normalize(fakeStateService.config)
    if (controller.unplacedPluginIdsFor([]).length !== 0
        || controller.unplacedPluginIdsFor(mixedSpecs.slice(0, 4)).length !== 0)
      fail("V1 spec changes retained an outdated capacity snapshot")
    fakeStateService.config = beforeCapacity
    if (!same(controller.unplacedPluginIdsFor(mixedSpecs),
          mixedSpecs.map(spec => spec.pluginId)))
      fail("revoked V1 state did not restore current capacity truth")
    fakeStateService.config = confirmedPartial
    if (!same(controller.unplacedPluginIdsFor(mixedSpecs), ["custom.e"]))
      fail("confirmed V1 target was ignored because of prior request state")
    if (!controller.reconcileV1PluginGroups(mixedSpecs.slice(1), true)
        || controller.unplacedPluginIdsFor(mixedSpecs.slice(1)).length !== 0
        || !controller.groupLocation("G:custom.e")
        || controller.groupLocation("G:custom.a") !== null)
      fail("V1 retry did not place the remainder and clear capacity")
    if (!controller.reconcileV1PluginGroups([]))
      fail("V1 capacity fixture cleanup failed")

    const protectedV2State = ShibumiConfig.normalize(fakeStateService.config)
    protectedV2State.presentation.shellStyle = "full"
    protectedV2State.layoutProtection.v2 = true
    fakeStateService.config = ShibumiConfig.normalize(protectedV2State)
    if (controller.restoreV1Layout(restoreOrder, restoreSplits)
        || !controller.v2Mode || !controller.v2LayoutProtected
        || !controller.activeLayoutProtected
        || controller.interactiveMutationAllowed(false)
        || !controller.interactiveMutationAllowed(true)
        || controller.setAllSplits(true) || controller.resetLayout()
        || controller.toggleSplit("boundaries", 0)
        || !controller.toggleSplit("boundaries", 0, true)
        || controller.v2Boundaries[0] !== true)
      fail("protected V2 interaction state did not activate independently")

    const v2Baseline = ShibumiConfig.normalize(fakeStateService.config)
    v2Baseline.layoutProtection.v2 = false
    fakeStateService.config = v2Baseline
    const fallbackV2 = V2LayoutModel.defaultLayout()
    fallbackV2.right[10] = "G:custom.r1"
    fallbackV2.right[11] = "G:custom.r2"
    fallbackV2.right[12] = "G:custom.r3"
    const fallbackV2State = ShibumiConfig.normalize(fakeStateService.config)
    fallbackV2State.v2Layout = fallbackV2
    fakeStateService.config = ShibumiConfig.normalize(fallbackV2State)
    const fallbackV2Specs = [
      { pluginId: "custom.r1", region: "right" },
      { pluginId: "custom.r2", region: "right" },
      { pluginId: "custom.r3", region: "right" },
      { pluginId: "custom.target", region: "right" }
    ]
    if (!controller.reconcileV2PluginGroups(
          fallbackV2Specs, false, true)
        || controller.groupLocation("G:custom.target").region !== "left"
        || controller.groupLocation("G:custom.target").index !== 3
        || controller.unplacedPluginIdsFor(fallbackV2Specs).length !== 0)
      fail("V2 fallback placement did not settle atomically")
    fakeStateService.config = v2Baseline

    const fullV2 = V2LayoutModel.defaultLayout()
    fullV2.left[3] = "G:custom.l1"
    fullV2.left[8] = "G:custom.l2"
    fullV2.left[9] = "G:custom.l3"
    fullV2.left.push("G:custom.l4", "G:custom.l5", "G:custom.l6")
    fullV2.right[10] = "G:custom.move"
    fullV2.right[11] = "G:custom.r1"
    fullV2.right[12] = "G:custom.r2"
    const fullV2State = ShibumiConfig.normalize(fakeStateService.config)
    fullV2State.v2Layout = fullV2
    fakeStateService.config = ShibumiConfig.normalize(fullV2State)
    const v2MixedSpecs = [
      { pluginId: "custom.blocked", region: "left" },
      { pluginId: "custom.l1", region: "left" },
      { pluginId: "custom.l2", region: "left" },
      { pluginId: "custom.l3", region: "left" },
      { pluginId: "custom.l4", region: "left" },
      { pluginId: "custom.l5", region: "left" },
      { pluginId: "custom.l6", region: "left" },
      { pluginId: "custom.move", region: "left" },
      { pluginId: "custom.r1", region: "right" },
      { pluginId: "custom.r2", region: "right" }
    ]
    fakeBar.layoutTransitionsSupported = true
    const requestsBeforeV2 = fakeBar.transitionRequests
    if (controller.reconcileV2PluginGroups(v2MixedSpecs, true, true)
        || fakeBar.transitionRequests !== requestsBeforeV2
        || !same(controller.unplacedPluginIdsFor(v2MixedSpecs),
          ["custom.blocked"]))
      fail("strict scoped reconciliation accepted a partial V2 plan")
    fakeStateService.rejectWrites = true
    if (controller.reconcileV2PluginGroups(v2MixedSpecs, true, true, true)
        || fakeBar.transitionRequests !== requestsBeforeV2 + 1
        || !same(controller.unplacedPluginIdsFor(v2MixedSpecs),
          ["custom.blocked"]))
      fail("rejected V2 request changed confirmed capacity truth")
    fakeStateService.rejectWrites = false
    if (!controller.reconcileV2PluginGroups(v2MixedSpecs, true, true, true)
        || fakeBar.transitionRequests !== requestsBeforeV2 + 2
        || !same(controller.unplacedPluginIdsFor(v2MixedSpecs),
          ["custom.blocked"])
        || controller.v2Slots.left[12] !== "G:custom.move"
        || controller.v2Slots.right[10] !== "G1")
      fail("confirmed V2 partial plan lost its swap or capacity remainder")
    fakeStateService.config = v2Baseline
    fakeBar.layoutTransitionsSupported = false
    if (controller.unplacedPluginIdsFor([]).length !== 0)
      fail("V2 spec changes retained an outdated capacity snapshot")

    if (!controller.reconcileV2PluginGroups([
          { pluginId: "custom.v2", region: "left" }
        ])
        || controller.groupLocation("G:custom.v2") === null
        || !controller.moveGroupToSlot("G:custom.v2", "right", 0)
        || controller.groupLocation("G:custom.v2").region !== "right"
        || !controller.reconcileV2PluginGroups([])
        || controller.groupLocation("G:custom.v2") !== null
        || !controller.reconcileV2PluginGroups([
          { pluginId: "custom.reset", region: "right" }
        ])
        || !controller.resetLayout()
        || controller.groupLocation("G:custom.reset") !== null)
      fail("V2 third-party group lifecycle transaction")

    const block = (compactInk, seams = 0) => ({compactInk, gaps: 29 * seams})
    const fitPaper = (h, ws) => Paper.fit(h, block(118 + 28.6*ws, 4), block(0), block(112, 1), block(58, 2), block(381, 11))
    const full = fitPaper(1125, 5), tight = fitPaper(900, 10)
    if (full.f < .8 || full.k !== .66 || Math.abs(full.offset + 479*full.f + 400*full.k - 533.5) > 1e-6)
      fail('paper lower block clearance')
    if (tight.f < .65 || Math.abs(955*tight.f + 576*tight.k - 842) > 1e-6) fail('paper ten workspace fit')
    const centered = Paper.fit(1125, block(261, 1), block(0), block(112), block(58, 1), block(381))
    if (centered.offset || centered.k !== 1 || centered.f !== 1) fail('paper default centre')
    if (Paper.fit(1125, block(500), block(0), block(112), block(0), block(50)).offset !== 69.5)
      fail('paper upper block clearance')
    const gust = t => Paper.breeze(t, Qt.vector4d(.085, 4.7, .5, 0))
    if (gust(.4) || gust(6.6) || gust(.85) <= 0 || gust(1.4) >= 0) fail('gust arrival, reversal or settling')
    const side = ShibumiConfig.defaultV3Layout()
    const paper = {version: 1, v3Layout: side, presentation: {shellStyle: 'paper'}}
    const clean = ShibumiConfig.normalize(paper)
    if ('v3Gaps' in clean || !same(clean.v3Layout, side)) fail('legacy paper changed')
    paper.v3Gaps = {G1: 0, G3: 1, G9: 0, G7: 2, 'G3.bell': 1, 'G3.tray': 2, 'G8.clock': 2,
      G5: -1, G6: true, G8: 3, G11: '1', G12: null, G15: 1.5, 'G:demo': 1, unknown: 2}
    const mixed = ShibumiConfig.normalize(paper)
    if (!same(mixed.v3Gaps, {G7: 2, G9: 0, 'G3.bell': 1, 'G3.tray': 2, 'G8.clock': 2})
        || !same(mixed, ShibumiConfig.normalize(mixed)) || !same(mixed.splits, clean.splits)) fail('paper gap readback')
    for (const bad of [false, null, [], '2', 42, {G3: 1, G8: 0}]) {
      paper.v3Gaps = bad
      if (!same(ShibumiConfig.normalize(paper), clean)) fail('invalid or redundant paper gaps saved')
    }
    const activity = {'G3.cup': 1, 'G3.rec': 2, 'G3.mic': 1}
    if (!same(ShibumiConfig.paperOverrides(activity), activity)
        || !same(Paper.parts({modelData:'G3', widget:{sideSigns:Object.keys(activity)}}),
          [['G3.cup',29],['G3.rec',29],['G3.mic',29]])) fail('active status seams')
    const stored = JSON.parse(JSON.stringify(side))
    stored.right = 'G7 G4 G5 G16 G17 G18 G6 G13 G11 G15 G14 G12'.split(' ')
    if (!same(ShibumiConfig.normalizedV3Layout(stored, false), stored)) fail('stored side order changed')
    const light = ShibumiConfig.normalize({version:1, v3LightForm:'floating', v3LightGaps:{G3:0,G4:'0',G7:1,'G3.bell':0},
      v3Arcs:{quick:{light:'bright'},hardware:{source:'gpu',light:'change'},ai:{source:'week'},
        clock:{source:'minutes',light:'dim'},media:{source:'bad',light:'off'},bogus:{light:'off'}}})
    if (light.v3LightForm !== 'floating' || !same(light.v3LightGaps,{G3:0}) || light.v3Gaps || !same(light.v3Arcs,{
      media:{light:'off'},ai:{source:'week'},hardware:{source:'gpu',light:'change'}})
      || !same(light,ShibumiConfig.normalize(light))) fail('Light overrides')
    if (!same(ShibumiConfig.arcOverrides({quick:{light:'dim',edge:'soft'},status:{edge:'clear'},workspaces:{edge:'soft'}}),
        {status:{edge:'clear'},quick:{edge:'soft'}})) fail('legacy Quick light or sparse edges')
    for (const bad of [undefined,'flush','float',false,null,['floating'],1,{G1:false,system:{source:'battery',light:'dim'}}]) {
      const legacy = ShibumiConfig.normalize({version:1,v3LightForm:bad,v3LightGaps:bad,v3Arcs:bad})
      if ('v3LightForm' in legacy || legacy.v3LightGaps || legacy.v3Arcs) fail('saved default Light settings')
    }
    for (const v3PaperColor of ['light', 'dark', 'theme', 'Light', 'gold', ['dark'], null, 1]) {
      const color = ShibumiConfig.normalize({version:1, v3PaperColor}).v3PaperColor
      if (color !== (['light', 'dark'].includes(v3PaperColor) ? v3PaperColor : undefined)) fail('paper colour')
    }
    for (const end of ['loop','coil','bow','loose','bad',null,2,['bow']]) {
      const config = ShibumiConfig.normalize({version:1,v3ThreadEnd:end,v3Thread:'color05'})
      const expected = ['coil','bow','loose'].includes(end) ? end : undefined
      if (config.v3ThreadEnd !== expected || config.v3Thread !== 'color05') fail('thread end normalization')
      if (typeof end !== 'string' || end === 'bad') continue
      const threshold = end === 'loop' ? 24 : 40
      for (const room of [8,threshold,threshold+.1,120]) {
        const points = [], add = (x,y) => points.push(y)
        const noop = () => {}
        Paper.drawThread({reset:noop,translate:noop,beginPath:noop,stroke:noop,moveTo:add,lineTo:add,
          bezierCurveTo:(a,b,c,d,x,y) => add(x,y)},36,'red',end,7,room)
        const lower = points.splice(-3)
        if (lower.join() !== [room+7,room-Paper.archHeight(room),room+7].join()
            || !!points.length !== (room > threshold) || Math.max(...points)+3 >= lower[1]) fail('cut clearance ' + end)
      }
    }
    for (const key of ['v3Thread','v3FrameColor','v3SignColor']) {
      for (const color of ['accent','foreground','color01','color02','color03','color04','color05','color06','color07']) {
        if (ShibumiConfig.normalize({version:1,[key]:color})[key] !== color) fail(key + ' choice')
      }
      for (const color of [null, '', 'same', 'gold', 'color08', 'toString', ['color01'], '#ffffff']) {
        if (key in ShibumiConfig.normalize({version:1,[key]:color})) fail(key + ' default')
      }
    }
    marks.palette = {stateService:{config:light,arcSources:ShibumiConfig.ArcSources}}
    if (marks.source('system',['brightness','volume']) !== 'volume'
        || marks.source('hardware',['storage','memory']) !== 'memory'
        || marks.source('hardware',['cpu','gpu']) !== 'gpu'
        || marks.source('ai',['session']) !== 'session' || marks.source('ai',[]) !== undefined
        || marks.arcs.ai.source !== 'week') fail('Light reading fallback')
    if (side.right.map(id => marks.unit(id)).join() !== ['ai',...Array(5).fill('hardware'),...Array(6).fill('system')].join()
        || marks.rows.G6 === marks.hardware || marks.rows.G5 !== marks.hardware) fail('Light grouping')
    const cells = ['G7','G6','G12'].map((modelData,i) => ({modelData, whole:i === 1, y:39, height:28}))
    const pieces = [{key:'G7', ids:['G7'], y:0, end:30}, {key:'G6', ids:['G6','G12'], y:33, end:101}]
    const low = marks.islands([{interactive:true, y:0, height:60, contentY:18,
      block:{y:0, layout:{rows:[{cells}], pieces}}}])
    if (low.runs.length !== 2 || low.gaps.length || low.shown.length !== 1 || low.shown[0].top !== 20
        || low.shown[0].bottom !== 50 || !low.cells.G7) fail('Light clipped signs and providers')
    let last, pulses = 0
    const flash = {restart: () => ++pulses, stop: () => {}}
    function sample(key, value, owner = marks) {
      last = marks.observe(last, key ? {key, value, owner, hardware:true} : null, flash)
    }
    sample('cpu', .1); sample('memory', .7); sample('memory', .74)
    sample('memory', .2, controller); sample(null); sample('memory', .3, controller)
    if (pulses) fail('new, unavailable or sub-threshold reading flashed')
    sample('memory', .36, controller); sample('memory', .4, controller)
    if (pulses !== 1) fail('same reading did not accumulate a change')
    marks.palette = {strips: true}
    const cut = {boundary:true, gap:2, start:5, end:8, y:6.5, signEnd:0, signStart:24}
    if (!marks.directHit(cut, -4) || !marks.directHit(cut, 3.9) || marks.directHit(cut, 4)) fail('short cut')
    marks.editing = true
    if (!marks.directHit(cut, -6.4) || !marks.directHit(cut, 13.4) || marks.directHit(cut, -6.6)) fail('edit cut')
    cut.signStart = 12
    if (marks.directHit(cut, 6) || !marks.directHit(cut, 9.4, 17)) fail('cut overlaps sign')
    marks.editing = false
    for (const f of [1, .86, .72, .59]) {
      marks.factor = f
      if (!marks.directHit({key:'G5'}, .5) || marks.directHit({key:'G5'}, 11*f - 8*marks.zoom)
          || marks.directHit({key:'G2'}, 3.5*f) || marks.directHit({above:'G2'}, -3.5*f) || marks.directHit({above:'G8.clock'}, -3.2)
          || !marks.directHit({gap:2}, 3.9) || marks.directHit({gap:1}, 4)) fail('paper direct hit bounds')
    }
    const recovered = ShibumiConfig.normalize({version: 1, presentation: {shellStyle: 'light'},
      v3Layout: {left: []}, widgets: {G4: {enabledV2: true, enabledV3: false}, G5: {enabledV2: true}}})
    if (recovered.widgets.G4.enabledV3 !== false || !recovered.widgets.G5.enabledV3) fail('side repair')
    const old = JSON.parse(JSON.stringify(side))
    old.left.push("")
    old.right.pop()
    if (!same(ShibumiConfig.normalizedV3Layout(old, true), side)
        || ShibumiConfig.normalizedV3Layout(old, false)) fail("side upgrade")
    const horizontal = fakeStateService.config
    fakeStateService.config = Object.assign({}, horizontal,
      {presentation: {shellStyle: 'light'}, v3Layout: side})
    const start = writes
    function move(id, region, index) {
      const blocks = {}
      for (const key of Object.keys(side))
        blocks[key] = controller.order[key].filter(id => !id.startsWith('G:')).map(id => ({id}))
      return controller.insertSign(blocks, id, region, index)
    }
    if (move('G8', 'right', 0) || move('G4', 'right', 1) || move('G1', 'left', 9)
        || controller.swapGroups('G1', 'G2') || writes !== start) fail('side guards')
    if (!move('G4', 'right', 5) || controller.order.right.slice(1,6).join() !== 'G5,G16,G17,G4,G18'
        || !move('G3', 'center', 0) || !move('G2', 'center', 1) || !move('G1', 'center', 2)
        || controller.order.left.length || !move('G3', 'left', 0)
        || controller.order.center.join() !== 'G2,G1,G8,G9,G10' || writes !== start + 5
        || !same(fakeStateService.config.order, horizontal.order)
        || !same(fakeStateService.config.v2Layout, horizontal.v2Layout)) fail('side insert')

    const chip = controller.order.right.slice(1,6)
    if (move(chip, 'right', 6) || !move(chip, 'right', 7)
        || !same(controller.order.right.slice(2,7), chip) || !move(chip, 'center', 1)
        || !same(controller.order.center.slice(1,6), chip)) fail('move hardware run')

    const legacy = JSON.parse(JSON.stringify(side))
    legacy.left.splice(1, 0, 'G:demo.clock', 'G:demo.counter#2')
    fakeStateService.config = Object.assign({}, horizontal,
      {presentation: {shellStyle: 'paper'}, v3Layout: legacy, layoutProtection: {v3: true}})
    if (!controller.activeLayoutProtected || controller.interactiveMutationAllowed(false)
        || !controller.interactiveMutationAllowed(true) || controller.resetLayout())
      fail('paper lock outside edit mode or locked reset')
    if (!move('G2', 'left', 0)
        || controller.order.left.join() !== 'G2,G:demo.clock,G:demo.counter#2,G1,G3')
      fail('side edit lost legacy plugin entries')

    console.log("layout controller regression passed")
    Qt.exit(0)
  }
}
