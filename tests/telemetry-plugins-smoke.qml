pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "telemetry" as Telemetry
import "memory" as Memory
import "cpu" as Cpu
import "gpu" as Gpu
import "temperature" as Temperature
import "battery" as Battery
import "fixtures" as Fixtures

ShellRoot {
  id: root

  property int attempts: 0
  property int phase: 0
  property bool gpuFixtureParsed: false
  property int gpuSelectionPhase: 0

  function gpuTexts(item, hover) {
    if (!item.visible) return []
    if (hover && item.hoverEnabled && item.entered) item.entered()
    let texts = typeof item.text === "string" ? [item.text] : []
    for (let i = 0; i < item.children.length; i++)
      texts = texts.concat(gpuTexts(item.children[i], hover))
    return texts
  }

  function fail(message) {
    console.error("telemetry-plugins-smoke:", message)
    Qt.exit(1)
    throw new Error(message)
  }

  Telemetry.Service {
    id: telemetryService
    shell: fakeShell
    manifest: ({id: "hancore.shibumi.telemetry", version: "0.2.9", kinds: ["service"]})
    // Keep this fixture isolated from machine-specific hwmon inventory.
    thermalProbeEnabled: false
  }

  Cpu.Service {
    id: cpuService
    shell: fakeShell
    manifest: ({id: "hancore.shibumi.cpu", version: "0.2.9", kinds: ["service"]})
    gpuProbeEnabled: false
  }

  QtObject {
    id: fakeShell

    function serviceFor(pluginId) {
      if (pluginId === "hancore.shibumi.telemetry") return telemetryService
      if (pluginId === "hancore.shibumi.cpu") return cpuService
      if (pluginId === "hancore.shibumi.state") return fakeState
      return null
    }
  }

  QtObject {
    id: fakeState

    property string lastGroup: ""
    property string lastKey: ""
    property string lastValue: ""

    function setGroupSetting(group, key, value) {
      lastGroup = String(group)
      lastKey = String(key)
      lastValue = String(value)
      return true
    }
  }

  QtObject {
    id: fakeBar

    property var shell: fakeShell
    property bool vertical: false
    property int barSize: 28
    property string position: "top"
    property string fontFamily: "monospace"
    property color foreground: "#eeeeee"
    property color barForeground: foreground
    property color background: "#111111"
    property color urgent: "#88bbee"
    property int runCount: 0
    property string lastCommand: ""
    property var visualTokens: ({
      shellStyle: "shibumi",
      v2Shell: false,
      pillPaddingX: 9,
      slotHeight: 28,
      pillHeight: 24,
      pillRadius: 12,
      pill: "#332f2f",
      pillBorder: "#555050",
      pillBorderWidth: 1,
      pillShadow: "#000000",
      shadowEnabled: false,
      contentGap: 5,
      compactGap: 4,
      labelSize: 12,
      iconSize: 15,
      widgetHasFill: function(settings) {
        return settings && settings.color === "color05"
          && settings.colorMode === "fill"
      },
      widgetFillColor: function(settings) {
        return settings && settings.color === "color05"
          && settings.colorMode === "fill" ? "#cc8844" : "transparent"
      },
      widgetSurfaceOpacity: function(settings) {
        return settings && settings.surfaceOpacity !== undefined
          ? Number(settings.surfaceOpacity) : 1
      },
      widgetContentColor: function(settings, fallback) {
        return settings && settings.color === "color05"
          && settings.colorMode === "fill"
          && settings.tone === "background" ? "#111111" : fallback
      }
    })

    property string tooltip: ""
    function showTooltip(_target, text) { tooltip = text }
    function hideTooltip(_target) {}
    function requestPopout(_owner) {}
    function releasePopout(_owner) {}
    function switchPanelFrom(_owner, _direction) { return false }
    function run(command) {
      lastCommand = String(command || "")
      runCount++
    }
  }

  Loader {
    id: memoryLoader
    active: true
    sourceComponent: Component {
      Memory.BarWidget {
        bar: fakeBar
        settings: ({ compact: true })
      }
    }
  }

  Loader {
    id: cpuLoader
    active: true
    sourceComponent: Component {
      Cpu.BarWidget {
        bar: fakeBar
        settings: ({ compact: false })
      }
    }
  }

  Loader {
    id: cpuCompactLoader
    active: true
    sourceComponent: Component {
      Cpu.BarWidget {
        bar: fakeBar
        settings: ({
          displayMode: "icon",
          color: "color05",
          colorMode: "border",
          tone: "background",
          surfaceOpacity: 0.4
        })
      }
    }
  }

  Loader {
    id: gpuLoader
    active: true
    sourceComponent: Component {
      Gpu.BarWidget {
        bar: fakeBar
        hostGroupId: "G:hancore.shibumi.gpu"
        settings: ({ displayMode: "icon", device: "auto" })
      }
    }
  }

  Loader {
    id: temperatureLoader
    active: true
    sourceComponent: Component {
      Temperature.BarWidget {
        bar: fakeBar
        hostGroupId: "G:hancore.shibumi.temperature"
        settings: ({ displayMode: "full", source: "cpu", unit: "metric" })
      }
    }
  }

  // Keep real panels alive while closed, without acquiring telemetry.
  Item { id: waterOwner; property bool opened: false
    property int temperatureC: 62; property string sourceLabel: "CPU"; property string temperatureUnit: "metric"; property string selectedSource: "cpu"
    function temperatureText(value) { return value + "°C" }
  }
  Cpu.CpuPanel {
    id: cpuWaterPanel
    anchorItem: waterOwner; ownerWidget: waterOwner; bar: fakeBar
    systemTelemetry: null
    gpuTelemetry: ({ available: true, utilization: 70, temperatureC: 48, memoryTotalMiB: 0, acquire: function() {}, release: function() {} })
  }
  Memory.MemoryPanel {
    id: memoryWaterPanel
    anchorItem: waterOwner; ownerWidget: waterOwner; bar: fakeBar
    telemetry: null
  }

  Fixtures.PowerTestService { id: ringPower; hasBattery: true }
  Battery.BatteryPanel { id: batteryWaterPanel; anchorItem: waterOwner; ownerWidget: waterOwner; bar: fakeBar; powerService: ringPower }
  Temperature.TemperaturePanel { id: thermalWaterPanel; anchorItem: waterOwner; ownerWidget: waterOwner; bar: fakeBar; telemetry: null }

  function checkWaterAnimationCost() {
    function rings(item) {
      return Array.from(item.children || []).reduce((out, child) =>
        out.concat(child.water === true ? [child] : rings(child)), [])
    }
    const waterRings = rings(cpuWaterPanel).concat(rings(memoryWaterPanel), rings(batteryWaterPanel), rings(thermalWaterPanel))
    if (waterRings.length !== 5) return root.fail("panel water rings missing")
    const states = []
    for (const open of [false, true, false]) {
      waterOwner.opened = open
      // Closing must also stop an in-flight level transition.
      if (open) {
        const ring = rings(cpuWaterPanel)[0]
        ring.percent = 0; ring.displayedPercent = 0
        if (ring.animating) return root.fail("empty water ring still ticking")
        waterRings.forEach(ring => ring.percent = 75)
      }
      const running = waterRings.map(ring => ring.animating)
      states.push({open: open, running: running})
      if (!waterRings.every(ring => ring.panelOpen === open && ring.animating === open))
        return root.fail("water animation escaped panel-open cost guard")
      memoryWaterPanel.sweepVisible = true
      if (rings(memoryWaterPanel)[0].animating)
        return root.fail("memory ring animates behind sweep page")
      memoryWaterPanel.sweepVisible = false
      const batteryRing = rings(batteryWaterPanel)[0]
      if (batteryRing.plasmaAnimating !== open) return root.fail("plasma escaped panel-open guard")
      ringPower.charging = false
      batteryRing.percent = 5
      if (batteryRing.animating !== open || batteryRing.plasmaAnimating !== open) return root.fail("discharge wave/plasma escaped its cost guard")
      ringPower.charging = true
    }
    console.log("PANEL_WATER_COST", JSON.stringify(states))
  }

  Timer {
    interval: 40
    running: true
    repeat: true
    onTriggered: {
      root.attempts++
      const memory = memoryLoader.item
      const cpu = cpuLoader.item
      const cpuCompact = cpuCompactLoader.item
      const gpu = gpuLoader.item
      const temperature = temperatureLoader.item
      if (!memory || !cpu || !cpuCompact || !gpu || !temperature
          || root.attempts < 4) return
      if (root.attempts > 100) return root.fail("widgets did not become ready")

      if (!telemetryService.ready || !cpuService.ready) return
      if (!root.gpuFixtureParsed) {
        telemetryService.thermal.parseDetailed("55|63|90|105|44|82|90|39")
        cpuService.gpu.parse([
          "device|pci:0000:03:00.0|sysfs|17|49|0|0|"
            + "AMD Ryzen 9 7950X Integrated Graphics|amdgpu|6.14.2|card0",
          "device|pci:0000:04:00.0|sysfs|73|61|4096|16384|"
            + "AMD Radeon RX 7900 XTX|amdgpu|6.14.2|card1",
          "status|ok"
        ].join("\n"))
        root.gpuFixtureParsed = true
        return
      }

      if (root.gpuSelectionPhase === 0) {
        if (gpu.availableGpus.length !== 2
            || gpu.selectedDeviceId !== "pci:0000:04:00.0"
            || gpu.selectedGpu.utilization !== 73
            || !gpu.setGpuDevice("pci:0000:03:00.0")
            || fakeState.lastGroup !== "G:hancore.shibumi.gpu"
            || fakeState.lastKey !== "device"
            || fakeState.lastValue !== "pci:0000:03:00.0")
          return root.fail("automatic GPU source or persistence")
        gpu.settings = ({
          displayMode: "icon", device: "pci:0000:03:00.0"
        })
        root.gpuSelectionPhase = 1
        return
      }
      if (root.gpuSelectionPhase === 1) {
        if (gpu.selectedDeviceId !== "pci:0000:03:00.0"
            || gpu.selectedGpu.name !== "AMD Ryzen 9 7950X Integrated Graphics"
            || gpu.selectedGpu.utilization !== 17
            || gpu.configuredDeviceMissing)
          return root.fail("integrated GPU source selection")
        gpu.settings = ({ displayMode: "icon", device: "pci:missing" })
        root.gpuSelectionPhase = 2
        return
      }
      if (root.gpuSelectionPhase === 2) {
        if (!gpu.configuredDeviceMissing
            || gpu.selectedDeviceId !== "pci:0000:04:00.0")
          return root.fail("missing GPU automatic fallback")
        if (gpu.setGpuDevice("pci:missing"))
          return root.fail("unavailable GPU source accepted")
        gpu.settings = ({
          displayMode: "icon", device: "pci:0000:04:00.0"
        })
        root.gpuSelectionPhase = 3
        return
      }

      if (root.phase === 1) {
        if (!gpu.opened || !gpu.panelLoaded || !gpu.panelItem
            || !temperature.opened
            || !temperature.panelLoaded || !temperature.panelItem) return
        if (gpu.panelItem.sourceChoiceCount !== 3
            || gpu.panelItem.sourceCursor !== 1
            || !gpu.panelItem.moveSourceCursor(0, -1)
            || gpu.panelItem.sourceCursor !== 0)
          return root.fail("GPU source keyboard cursor")
        cpuService.gpu.parse([
          "device|pci:0000:03:00.0|sysfs|19|50|0|0|"
            + "AMD Ryzen 9 7950X Integrated Graphics|amdgpu|6.14.2|card0",
          "device|pci:0000:04:00.0|sysfs|75|62|4096|16384|"
            + "AMD Radeon RX 7900 XTX|amdgpu|6.14.2|card1|Sapphire|AMD|1240|32|48|73",
          "status|ok"
        ].join("\n"))
        const readings = root.gpuTexts(gpu.panelItem, false)
        if (!["Sapphire · AMD", "SAPPHIRE · 0000:04:00.0", "HOTSPOT", "73°C", "POWER", "48 W", "FAN", "1240 RPM · 32%", "DRIVER", "6.14.2"]
            .every(text => readings.includes(text))) return root.fail("GPU identity or sensor rows")
        if (gpu.panelItem.sourceCursor !== 0
            || !gpu.panelItem.activateSourceCursor()
            || fakeState.lastGroup !== "G:hancore.shibumi.gpu"
            || fakeState.lastKey !== "device"
            || fakeState.lastValue !== "auto")
          return root.fail("GPU source keyboard navigation")
        if (temperature.temperatureUnit !== "imperial"
            || temperature.temperatureText(55) !== "131°F")
          return root.fail("imperial temperature rendering")
        if (!temperature.panelItem.moveUnitCursor(1)
            || temperature.panelItem.unitCursor !== 0
            || !temperature.panelItem.activateUnitCursor()
            || fakeState.lastKey !== "unit"
            || fakeState.lastValue !== "metric"
            || !temperature.panelItem.moveUnitCursor(1)
            || temperature.panelItem.unitCursor !== 1
            || !temperature.panelItem.activateUnitCursor()
            || fakeState.lastValue !== "imperial")
          return root.fail("temperature unit keyboard navigation")
        gpu.settings = ({displayMode: "full", device: "auto"})
        const peer = "device|pci:0000:03:00.0|sysfs|-1|-1|-1|8192|Intel GPU|xe||card2\n"
        cpuService.gpu.parse(peer + "partial\nstatus|ok")
        if (cpuService.gpu.utilization !== 75 || gpu.selectedDeviceId !== "pci:0000:04:00.0"
            || !cpuService.gpu.probeFailed || cpuService.gpu.devices.length !== 2)
          return root.fail("partial probe displaced automatic card")
        gpu.settings = ({device: "pci:0000:03:00.0"})
        const large = "device|pci:0000:04:00.0|sysfs|-1|-1|-1|"
        cpuService.gpu.parse(large + "16384|AMD|amdgpu||card1\npartial\nstatus|ok")
        if (gpu.selectedDeviceId !== "pci:0000:03:00.0") return root.fail("partial probe displaced pin")
        gpu.settings = ({displayMode: "full", device: "auto"})
        cpuService.gpu.parse(peer + large + "-1|AMD|amdgpu||card1\nstatus|ok")
        if (gpu.selectedDeviceId !== "pci:0000:04:00.0" || gpu.selectedGpu.memoryTotalMiB !== -1)
          return root.fail("sleep changed automatic GPU or invented a reading")
        cpuService.gpu.parse(peer + "status|ok")
        cpuService.gpu.parse("")
        const texts = root.gpuTexts(gpu.panelItem, false)
        if (gpu.panelItem.loadKnown || !texts.includes("--") || texts.includes("VRAM")
            || ["FAN", "HOTSPOT", "POWER", "DRIVER", "TEMPERATURE"].some(text => texts.includes(text))
            || !texts.includes("Last GPU refresh failed · showing previous sample")
            || !root.gpuTexts(gpu.panelItem.anchorItem, true).includes("--")
            || fakeBar.tooltip !== "Intel GPU · -- · --")
          return root.fail("missing GPU metrics or retained sample text")
        cpuService.gpu.parse(large + "16384|AMD|amdgpu||card1\nstatus|ok")
        cpuService.gpu.parse(peer + "partial\nstatus|ok")
        cpuService.gpu.parse("")
        cpuService.gpu.parse("")
        if (gpu.availableGpus.length !== 1 || gpu.selectedDeviceId !== "pci:0000:03:00.0")
          return root.fail("partial and failed probes did not age cards independently")
        cpuService.gpu.parse("")
        if (gpu.selectedGpu || cpuService.gpu.available || !cpuService.gpu.probeFailed)
          return root.fail("expired GPU readings still available")
        cpuService.gpu.parse("none|0|0|0|0\nstatus|ok")
        cpuService.gpu.parse("")
        if (!root.gpuTexts(gpu.panelItem, false).includes("Last GPU refresh failed"))
          return root.fail("GPU failure without previous sample")
        const xe = "device|pci:0000:00:02.0|sysfs|-1|-1|-1|-1|Arc B390|xe||card0|Dell|Intel|-1|-1|-1|-1|"
        const intel = row => cpuService.gpu.parse(xe + row + "\nstatus|ok")
        intel("100|1000|0|2500")
        if (gpu.panelItem.selectorVisible || gpu.panelItem.loadKnown || root.gpuTexts(gpu.panelItem, false).includes("idle"))
          return root.fail("single Intel GPU first sample")
        intel("1420|2500|900|2500")
        const values = root.gpuTexts(gpu.panelItem, false)
        if (!["12%", "900 MHz", "2500 MHz", "shared"].every(t => values.includes(t))
            || !root.gpuTexts(gpu.panelItem.anchorItem, true).includes("12%") || !fakeBar.tooltip.includes("12%"))
          return root.fail("Intel panel, bar or tooltip")
        intel("2920|4000|900|2500")
        if (!root.gpuTexts(gpu.panelItem, false).includes("idle")) return root.fail("zero load with requested clock")
        gpu.settings = ({device: "pci:missing"})
        if (!gpu.panelItem.selectorVisible) return root.fail("missing pin cannot be reset")
        gpu.close()
        temperature.close()
        root.phase = 2
        return
      }
      if (root.phase === 2) {
        if (gpu.opened || temperature.opened || temperature.panelLoaded) return
        temperature.settings = ({
          displayMode: "icon", source: "cpu", unit: "imperial"
        })
        if (temperature.iconGlyphHorizontalOffset !== 1)
          return root.fail("V1 temperature icon-only alignment")
        const v2Tokens = {}
        for (const key in fakeBar.visualTokens)
          v2Tokens[key] = fakeBar.visualTokens[key]
        v2Tokens.shellStyle = "full"
        v2Tokens.v2Shell = true
        fakeBar.visualTokens = v2Tokens
        if (temperature.iconGlyphHorizontalOffset !== 1)
          return root.fail("V2 temperature icon-only alignment")
        memoryLoader.active = false
        cpuLoader.active = false
        cpuCompactLoader.active = false
        gpuLoader.active = false
        temperatureLoader.active = false
        releaseCheck.restart()
        stop()
        return
      }

      if (memory.telemetry !== telemetryService.system
          || cpu.telemetry !== telemetryService.system
          || cpuCompact.telemetry !== telemetryService.system
          || cpu.gpuTelemetry !== cpuService.gpu
          || cpuCompact.gpuTelemetry !== cpuService.gpu
          || gpu.gpu !== cpuService.gpu)
        return root.fail("service resolution crossed plugin ownership")
      if (!memory.compact || !memory.horizontalValueVisible
          || cpu.compact || !cpuCompact.compact
          || !cpuCompact.percentageVisible
          || !cpuCompact.v1CustomFillActive
          || Math.abs(cpuCompact.renderedPillFillOpacity - 0.4) > 0.001
          || Math.abs(cpuCompact.renderedPillFillColor.a - 0.4) > 0.001
          || Math.abs(cpuCompact.widgetInk.r - 17 / 255) > 0.001
          || Math.abs(cpuCompact.widgetInk.g - 17 / 255) > 0.001
          || Math.abs(cpuCompact.widgetInk.b - 17 / 255) > 0.001
          || cpuCompact.effectiveAppearanceSettings.colorMode !== "fill"
          || cpuCompact.implicitWidth
            <= fakeBar.visualTokens.pillPaddingX * 2
              + fakeBar.visualTokens.iconSize
              + fakeBar.visualTokens.compactGap
          || cpuCompact.implicitWidth >= cpu.implicitWidth
          || gpu.displayMode !== "icon"
          || gpu.stateGroupId !== "G:hancore.shibumi.gpu"
          || gpu.selectedDeviceId !== "pci:0000:04:00.0"
          || !gpu.visible || gpu.implicitWidth <= 0
          || temperature.stateGroupId !== "G:hancore.shibumi.temperature"
          || temperature.temperatureUnit !== "metric"
          || temperature.temperatureText(55) !== "55°C"
          || temperature.iconSlotSize !== 14
          || temperature.iconGlyphHorizontalOffset !== 3
          || temperature.contentHorizontalOffset !== -1)
        return root.fail("widget settings were not retained"
          + " cpuCompact=" + cpuCompact.compact
          + " percentVisible=" + cpuCompact.percentageVisible
          + " fill=" + cpuCompact.v1CustomFillActive
          + " fillOpacity=" + cpuCompact.renderedPillFillOpacity
          + " fillAlpha=" + cpuCompact.renderedPillFillColor.a
          + " ink=" + cpuCompact.widgetInk
          + " mode=" + cpuCompact.effectiveAppearanceSettings.colorMode
          + " compactWidth=" + cpuCompact.implicitWidth
          + " fullWidth=" + cpu.implicitWidth)
      if (telemetryService.system.memoryConsumers !== 1
          || telemetryService.system.cpuConsumers !== 2)
        return root.fail("shared telemetry leases are not balanced per widget")
      if (cpuService.gpu.consumers !== 2)
        return root.fail("GPU widget and thermal service did not each own one GPU lease")
      if (telemetryService.thermal.consumers !== 1
          || !temperature.setTemperatureSource("memory")
          || fakeState.lastGroup !== "G:hancore.shibumi.temperature"
          || fakeState.lastKey !== "source" || fakeState.lastValue !== "memory")
        return root.fail("dynamic V1 temperature source persistence")
      if (!temperature.setTemperatureUnit("imperial")
          || fakeState.lastGroup !== "G:hancore.shibumi.temperature"
          || fakeState.lastKey !== "unit"
          || fakeState.lastValue !== "imperial")
        return root.fail("dynamic V1 temperature unit persistence")
      temperature.settings = ({
        displayMode: "full", source: "cpu", unit: "imperial"
      })
      if (!memory.openSystemMonitor()
          || fakeBar.lastCommand !== "omarchy-launch-or-focus-tui btop"
          || !cpu.openSystemMonitor()
          || fakeBar.lastCommand !== "omarchy-launch-or-focus-tui btop"
          || fakeBar.runCount !== 2)
        return root.fail("system monitor action did not use the Quattro TUI launcher")

      gpu.toggle()
      temperature.open()
      root.phase = 1
    }
  }

  Timer {
    id: releaseCheck
    interval: 0
    onTriggered: {
      if (telemetryService.system.memoryConsumers !== 0
          || telemetryService.system.cpuConsumers !== 0
          || cpuService.gpu.consumers !== 0
          || telemetryService.thermal.consumers !== 0)
        return root.fail("widget destruction leaked telemetry leases")
      root.checkWaterAnimationCost()
      console.log("telemetry plugins smoke passed")
      Qt.quit()
    }
  }
}
