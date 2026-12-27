pragma ComponentBehavior: Bound

import QtQuick
import "LayoutModel.js" as LayoutModel
import "V2LayoutModel.js" as V2LayoutModel
import "GroupRegistry.js" as GroupRegistry
import "ShellStyles.js" as Styles

Item {
  id: root

  property var bar: null
  property var stateService: null
  readonly property var config: stateService && stateService.config
    ? stateService.config : ({})
  readonly property var style: Styles.lookup(config.presentation?.shellStyle) || Styles.families.v1
  readonly property string family: style.family
  readonly property string layoutKey: family + "Layout"
  readonly property bool v2Mode: family === "v2"
  readonly property bool usesSlots: v2Mode || family === "v3"
  readonly property var layoutProtection: config && config.layoutProtection
    ? config.layoutProtection : ({ v1: false, v2: false })
  readonly property bool v1LayoutProtected: layoutProtection.v1 === true
  readonly property bool v2LayoutProtected: layoutProtection.v2 === true
  readonly property bool activeLayoutProtected: layoutProtection[family] === true
  readonly property var v1Slots: LayoutModel.validOrder(
    config ? config.order : null)
    ? LayoutModel.copyOrder(config.order) : LayoutModel.defaultOrder()
  readonly property var v1SlotRoles: LayoutModel.validSlotRoles(
    config ? config.v1SlotRoles : null, v1Slots)
    ? config.v1SlotRoles : LayoutModel.slotRoles(v1Slots)
  readonly property var v2Slots: {
    if (family === "v3" && config.v3Layout) return config.v3Layout
    const slots = config.v2Layout
    return V2LayoutModel.valid(slots) ? V2LayoutModel.copy(slots) : V2LayoutModel.defaultLayout()
  }
  readonly property var v2Boundaries: family !== "v3" && config
    && Array.isArray(config.v2Boundaries)
    && config.v2Boundaries.length === 2
      ? config.v2Boundaries.slice() : [false, false]
  readonly property var order: family === "v3" ? v2Slots : usesSlots
    ? V2LayoutModel.visibleOrder(v2Slots)
    : v1Slots
  readonly property var splits: LayoutModel.validSplits(
    config ? config.splits : null, v1Slots)
    ? LayoutModel.copySplits(config.splits, v1Slots)
    : LayoutModel.resizeSplits(LayoutModel.defaultSplits(), v1Slots)

  visible: false
  width: 0
  height: 0

  readonly property bool legacyMutationAllowed: !bar || bar.legacyLayoutMutationAllowed !== false
  readonly property bool mutationAdmitted: !bar
    || !("mutationAdmissionReady" in bar)
    || bar.mutationAdmissionReady === true
  readonly property bool mutationBusy: !mutationAdmitted
    || !!(bar && bar.layoutTransitionBusy === true)
    || !!(stateService && stateService.writePending === true)

  function interactiveMutationAllowed(editingValue) {
    return !mutationBusy && (editingValue === true || !activeLayoutProtected)
  }

  function groupLocation(groupId) {
    if (family === "v3") {
      for (const region of V2LayoutModel.Regions) {
        const index = order[region].indexOf(groupId)
        if (index >= 0) return { region, index, groupId }
      }
      return null
    }
    return usesSlots
      ? V2LayoutModel.locationFor(v2Slots, groupId)
      : LayoutModel.locationFor(currentV1Order(), groupId)
  }

  function unplacedPluginIdsFor(specs) {
    const result = []
    if (!Array.isArray(specs)) return result
    for (const spec of specs) {
      const id = String(spec && spec.pluginId || "")
      const group = usesSlots ? V2LayoutModel.dynamicGroupId(id) : LayoutModel.dynamicGroupId(id)
      const placed = family === "v3" || (usesSlots ? V2LayoutModel.locationFor(v2Slots, group) : LayoutModel.locationFor(v1Slots, group))
      if (group !== "" && !placed && result.indexOf(id) < 0) result.push(id)
    }
    return result
  }

  function currentV1Order() {
    const liveOrder = stateService && stateService.config
      ? stateService.config.order : null
    return LayoutModel.validOrder(liveOrder)
      ? LayoutModel.copyOrder(liveOrder) : LayoutModel.copyOrder(v1Slots)
  }

  function currentV1Splits(orderValue) {
    const sourceOrder = LayoutModel.validOrder(orderValue)
      ? orderValue : currentV1Order()
    const liveSplits = stateService && stateService.config
      ? stateService.config.splits : null
    return LayoutModel.validSplits(liveSplits, sourceOrder)
      ? LayoutModel.copySplits(liveSplits, sourceOrder)
      : LayoutModel.resizeSplits(splits, sourceOrder)
  }

  function splitEnabled(region, index) {
    if (family === "v3") return false
    if (v2Mode && String(region || "") === "boundaries") {
      const value = Number(index)
      return Number.isInteger(value) && value >= 0 && value < 2
        && v2Boundaries[value] === true
    }
    return LayoutModel.splitEnabled(splits, region, index, v1Slots)
  }

  function persist(nextOrder, nextSplits) {
    if (mutationBusy) return false
    if (!stateService || typeof stateService.setLayout !== "function") return false
    if (!LayoutModel.validOrder(nextOrder)
        || !LayoutModel.validSplits(nextSplits, nextOrder)) return false
    const currentOrder = currentV1Order()
    const currentSplits = currentV1Splits(currentOrder)
    if (LayoutModel.sameOrder(currentOrder, nextOrder)
        && LayoutModel.sameSplits(currentSplits, nextSplits, nextOrder)) return false
    return stateService.setLayout(LayoutModel.copyOrder(nextOrder),
      LayoutModel.copySplits(nextSplits, nextOrder))
  }

  // Index is a gap in the original sequence, including hidden signs.
  function insertSign(blocks, source, region, index) {
    const run = Array.isArray(source) ? source : [source]
    if (family !== "v3" || mutationBusy || !run.length || run.includes("G8")
        || !V2LayoutModel.Regions.includes(region) || !Number.isInteger(index)
        || index < 0 || index > blocks[region].length) return false
    const next = {}
    let found = false
    for (const key of V2LayoutModel.Regions) {
      const ids = next[key] = blocks[key].map(e => e.id)
      const from = ids.indexOf(run[0])
      if (from < 0) continue
      found = true
      // Hidden entries can lie between peers. Leave them in the block.
      if (key === region) {
        index -= ids.slice(0, index).filter(id => run.includes(id)).length
        if (from === index) return false
      }
      next[key] = ids.filter(id => !run.includes(id))
      if (next[key].length + run.length !== ids.length) return false
    }
    if (!found) return false
    next[region].splice(index, 0, ...run)
    // Invisible legacy entries keep their slots across a side-bar edit.
    for (const key of V2LayoutModel.Regions)
      order[key].forEach((id, i) => { if (id.startsWith('G:')) next[key].splice(i, 0, id) })
    return stateService.setLayoutFamilyTransition({v3Layout: next})
  }

  function persistV2Layout(nextSlots) {
    if (mutationBusy || family === "v3") return false
    if (bar && bar.layoutTransitionsSupported === true)
      return bar.requestV2LayoutTransition({v2Layout: nextSlots})
    if (!legacyMutationAllowed) return false
    if (!stateService || typeof stateService.setV2Layout !== "function")
      return false
    const previousSlots = V2LayoutModel.copy(v2Slots)
    if (!previousSlots || !stateService.setV2Layout(nextSlots)) return false
    if (bar && typeof bar.syncV2DynamicLayout === "function"
        && !bar.syncV2DynamicLayout(nextSlots)) {
      if (!stateService.setV2Layout(previousSlots))
        console.warn("V2 layout rollback failed after host sync rejection")
      return false
    }
    return true
  }

  function swapGroups(sourceGroupId, targetGroupId) {
    if (usesSlots) {
      const nextSlots = V2LayoutModel.swapGroups(
        v2Slots, sourceGroupId, targetGroupId)
      return nextSlots ? persistV2Layout(nextSlots) : false
    }
    const currentOrder = currentV1Order()
    const nextOrder = LayoutModel.swapGroups(
      currentOrder, sourceGroupId, targetGroupId)
    return nextOrder ? persist(nextOrder, currentV1Splits(currentOrder)) : false
  }

  function moveGroupToSlot(sourceGroupId, targetRegion, targetIndex) {
    if (usesSlots) {
      const nextSlots = V2LayoutModel.moveGroupToSlot(
        v2Slots, sourceGroupId, targetRegion, targetIndex)
      return nextSlots ? persistV2Layout(nextSlots) : false
    }
    const currentOrder = currentV1Order()
    const nextOrder = LayoutModel.moveGroupToSlot(
      currentOrder, sourceGroupId, targetRegion, targetIndex)
    return nextOrder ? persist(nextOrder, currentV1Splits(currentOrder)) : false
  }

  function addV1Slot(region) {
    if (usesSlots) return false
    const currentOrder = currentV1Order()
    const nextOrder = LayoutModel.addSlot(currentOrder, region)
    const nextSplits = nextOrder
      ? LayoutModel.resizeSplits(currentV1Splits(currentOrder), nextOrder) : null
    return nextOrder && nextSplits ? persist(nextOrder, nextSplits) : false
  }

  function removeV1Slot(region) {
    if (usesSlots) return false
    const currentOrder = currentV1Order()
    const next = LayoutModel.removeSlot(
      currentOrder, currentV1Splits(currentOrder), region)
    return next ? persist(next.order, next.splits) : false
  }

  function removeV1SlotAt(region, index) {
    if (usesSlots) return false
    const currentOrder = currentV1Order()
    const next = LayoutModel.removeSlotAt(
      currentOrder, currentV1Splits(currentOrder), region, index)
    return next ? persist(next.order, next.splits) : false
  }

  function restoreV1Layout(orderValue, splitsValue) {
    if (usesSlots || !LayoutModel.validOrder(orderValue)
        || !LayoutModel.validSplits(splitsValue, orderValue)) return false
    const currentOrder = currentV1Order()
    const currentSplits = currentV1Splits(currentOrder)
    return LayoutModel.sameOrder(currentOrder, orderValue)
      && LayoutModel.sameSplits(currentSplits, splitsValue, orderValue)
      || persist(orderValue, splitsValue)
  }

  function canRemoveV1PluginGroup(pluginId) {
    const groupId = LayoutModel.dynamicGroupId(pluginId)
    if (groupId === "") return false
    const currentOrder = currentV1Order()
    if (!LayoutModel.locationFor(currentOrder, groupId)) return true
    return LayoutModel.removeDynamicGroup(currentOrder,
      currentV1Splits(currentOrder), groupId) !== null
  }

  function v1GroupDisabled(groupId) {
    void(config)
    return stateService && stateService.ready === true
      && typeof stateService.groupEnabledForVariant === "function"
      && stateService.groupEnabledForVariant(groupId, "v1") === false
  }

  function planV1PluginGroups(specs, stateValues, previousNative) {
    const order = currentV1Order()
    const inactive = Array.isArray(specs) ? LayoutModel.GroupIds.concat(
      specs.map(function(spec) {
        return LayoutModel.dynamicGroupId(spec && spec.pluginId)
      })).filter(function(group) {
      const requested = stateValues && stateValues[group]
      return group !== "" && (requested && typeof requested.v1 === "boolean"
        ? requested.v1 === false : v1GroupDisabled(group))
    }) : []
    return LayoutModel.reconcilePluginGroups(
      order, currentV1Splits(order), specs, inactive, previousNative)
  }

  function reconcileV1PluginGroups(specs, allowPartialValue, previousNative) {
    if (mutationBusy) return false
    const currentOrder = currentV1Order()
    const currentSplits = currentV1Splits(currentOrder)
    const next = planV1PluginGroups(specs, null, previousNative)
    if (!next || (next.unplaced.length > 0 && allowPartialValue !== true)) return false
    if (LayoutModel.sameOrder(currentOrder, next.order)
        && LayoutModel.sameSplits(currentSplits, next.splits, next.order))
      return true
    return persist(next.order, next.splits)
  }

  function reconcileV2PluginGroups(specs, syncValue, followRegionsValue, allowPartialValue) {
    // Light projects native entries independently, without rewriting the host.
    if (family === "v3") return true
    if (!usesSlots || !stateService
        || typeof stateService.setV2Layout !== "function") return false
    const current = V2LayoutModel.copy(v2Slots)
    const next = V2LayoutModel.reconcilePluginGroups(
      current, specs, followRegionsValue === true)
    if (!next || (next.unplaced.length > 0 && allowPartialValue !== true) || mutationBusy) return false
    if (bar && bar.layoutTransitionsSupported === true) {
      if (syncValue === true) {
        const host = bar, writer = stateService, serial = writer.writeSerial
        if (writer.ready === true && writer.writePending === false
            && Number.isInteger(serial) && host.mutationAdmissionReady === true
            && V2LayoutModel.same(current, next.layout)
            && typeof host.currentLayoutSnapshot === "function"
            && typeof host.planV2DynamicLayout === "function") {
          const observed = host.currentLayoutSnapshot()
          const planned = host.planV2DynamicLayout(observed, next.layout)
          if (GroupRegistry.validNativeLayout(observed)
              && GroupRegistry.validNativeLayout(planned) && writer.same(observed, planned)
              && stateService === writer && bar === host
              && writer.ready === true && writer.writePending === false
              && writer.writeSerial === serial && !mutationBusy
              && host.mutationAdmissionReady === true
              && V2LayoutModel.same(current, v2Slots)
              && writer.same(observed, host.currentLayoutSnapshot())) return true
        }
        return bar.requestV2LayoutTransition({v2Layout: next.layout})
      }
      // The legacy provider chain must not consume queued State as saved.
      return V2LayoutModel.same(current, next.layout)
    }
    if (!legacyMutationAllowed) return false
    if (V2LayoutModel.same(current, next.layout)) {
      return syncValue === true && bar
        && typeof bar.syncV2DynamicLayout === "function"
        ? bar.syncV2DynamicLayout(next.layout) : true
    }
    if (!stateService.setV2Layout(next.layout)) return false
    if (syncValue === true && bar
        && typeof bar.syncV2DynamicLayout === "function"
        && !bar.syncV2DynamicLayout(next.layout)) {
      if (!stateService.setV2Layout(current))
        console.warn("V2 reconciliation rollback failed after host sync rejection")
      return false
    }
    return true
  }

  function baseV1SlotCount(region) {
    return LayoutModel.baseCount(region)
  }

  function maxV1SlotCount(region) {
    return LayoutModel.maxCount(region)
  }

  function isExtraV1Slot(region, index) {
    return LayoutModel.isExtraSlot(currentV1Order(), region, index)
  }

  function addV2Slot(region) {
    if (!usesSlots) return false
    const next = V2LayoutModel.addSlot(v2Slots, region)
    return next ? persistV2Layout(next) : false
  }

  function removeV2Slot(region) {
    if (!usesSlots) return false
    const next = V2LayoutModel.removeSlot(v2Slots, region)
    return next ? persistV2Layout(next) : false
  }

  function baseV2SlotCount(region) {
    const limit = V2LayoutModel.Limits[String(region || "")]
    return limit ? Number(limit.min) || 0 : 0
  }

  function maxV2SlotCount(region) {
    const limit = V2LayoutModel.Limits[String(region || "")]
    return limit ? Number(limit.max) || 0 : 0
  }

  function removeV2SlotAt(region, index) {
    if (!usesSlots) return false
    const next = V2LayoutModel.removeSlotAt(v2Slots, region, index)
    return next ? persistV2Layout(next) : false
  }

  function toggleSplit(region, index, editingValue) {
    if (family === "v3") return false
    if (!interactiveMutationAllowed(editingValue)) return false
    if (v2Mode && String(region || "") === "boundaries")
      return stateService
        && typeof stateService.toggleV2Boundary === "function"
        ? stateService.toggleV2Boundary(index) : false
    const currentOrder = currentV1Order()
    const nextSplits = LayoutModel.toggleSplit(
      currentV1Splits(currentOrder), region, index, currentOrder)
    return nextSplits ? persist(currentOrder, nextSplits) : false
  }

  function setAllSplits(enabled) {
    if (family === "v3" || !interactiveMutationAllowed(false)) return false
    if (v2Mode)
      return stateService
        && typeof stateService.setAllV2Separators === "function"
        ? stateService.setAllV2Separators(enabled) : false
    const currentOrder = currentV1Order()
    const nextSplits = LayoutModel.allSplits(enabled, currentOrder)
    return nextSplits ? persist(currentOrder, nextSplits) : false
  }

  function resetV2Layout() {
    if (!interactiveMutationAllowed(false)) return false
    if (family === "v3") return stateService.resetV3Layout()
    if (v2Mode && bar && bar.layoutTransitionsSupported === true) {
      const separators = {}
      for (const group of V2LayoutModel.GroupIds) separators[group] = null
      return bar.requestV2LayoutTransition({v2Layout: V2LayoutModel.defaultLayout(),
        v2Boundaries: [false, false], separators: separators})
    }
    if (!legacyMutationAllowed || !v2Mode || !stateService
        || typeof stateService.resetV2Layout !== "function") return false
    if (!stateService.resetV2Layout()) return false
    return !bar || typeof bar.syncV2DynamicLayout !== "function"
      ? true : bar.syncV2DynamicLayout(V2LayoutModel.defaultLayout())
  }

  function restoreV2Layout(value) {
    if (mutationBusy) return false
    if (!usesSlots || !stateService
        || typeof stateService.setV2Layout !== "function") return false
    if (family === "v3") return stateService.same(v2Slots, value)
      || stateService.setLayoutFamilyTransition({v3Layout: value})
    const target = V2LayoutModel.copy(value)
    if (!target) return false
    return V2LayoutModel.same(v2Slots, target)
      || stateService.setV2Layout(target)
  }

  function resetLayout() {
    if (usesSlots) return resetV2Layout()
    if (!interactiveMutationAllowed(false)) return false
    return stateService && typeof stateService.resetLayout === "function"
      ? stateService.resetLayout() : false
  }
}
