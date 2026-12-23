pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "telemetry" as Telemetry
import "cpu" as Cpu
import "powerstate" as PowerState

ShellRoot {
  id: root

  function check(condition, message) {
    if (!condition) {
      Qt.exit(1)
      throw new Error(message)
    }
  }

  Telemetry.Service {
    id: telemetry
    shell: fakeShell
    thermalProbeEnabled: false
    manifest: ({id: "hancore.shibumi.telemetry", version: "0.2.12", kinds: ["service"]})
  }

  Cpu.Service {
    id: cpu
    shell: fakeShell
    gpuProbeEnabled: false
    manifest: ({id: "hancore.shibumi.cpu", version: "0.2.12", kinds: ["service"]})
  }

  QtObject {
    id: fakeShell
    function serviceFor(pluginId) {
      return pluginId === "hancore.shibumi.cpu" ? cpu : null
    }
  }

  PowerState.Service {
    id: power
    shell: fakeShell
    manifest: ({id: "hancore.shibumi.power-state", version: "0.2.12", kinds: ["service"]})
    batterySnapshotOverride: ({ready: false})
    commandOverrides: ({}) // This pure projection smoke may never launch helpers.
  }

  property int attempts: 0
  Timer {
    interval: 20
    running: true
    repeat: true
    onTriggered: {
      root.check(++root.attempts < 100, "service admission timed out")
      if (!telemetry.ready || !cpu.ready || !power.ready) return
      stop()
      root.check(telemetry.contractVersion === 1 && telemetry.ready,
        "telemetry contract is not ready")
      root.check(telemetry.system !== null && cpu.gpu !== null,
        "telemetry owners are missing")

      telemetry.system.parseMemory(
        "MemTotal: 8192000 kB\nMemAvailable: 4096000 kB\n"
        + "MemFree: 1024000 kB\nBuffers: 512000 kB\nCached: 2048000 kB\n")
      root.check(telemetry.system.memTotalMiB === 8000,
        "memory total parsing changed")
      root.check(telemetry.system.memAvailableMiB === 4000,
        "memory available parsing changed")
      root.check(telemetry.system.memPercent === 50,
        "memory utilization parsing changed")

      telemetry.system.previousCpuIdle = -1
      telemetry.system.previousCpuTotal = -1
      telemetry.system.parseCpu("cpu 100 0 100 800 0 0 0 0\n")
      telemetry.system.parseCpu("cpu 150 0 150 900 0 0 0 0\n")
      root.check(telemetry.system.cpuPercent === 50,
        "CPU delta parsing changed")

      cpu.gpu.parse("sysfs|42|61|0|0\nstatus|ok")
      root.check(cpu.gpu.backend === "sysfs"
        && cpu.gpu.utilization === 42
        && cpu.gpu.temperatureC === 61,
        "GPU parsing changed")

      cpu.gpu.parse([
        "nvidia|52|63|2048|8192",
        "meta|NVIDIA GeForce RTX 2080 SUPER|nvidia|610.43.03",
        "status|ok"
      ].join("\n"))
      root.check(cpu.gpu.name === "NVIDIA GeForce RTX 2080 SUPER"
        && cpu.gpu.driverName === "nvidia"
        && cpu.gpu.driverVersion === "610.43.03",
        "NVIDIA model or driver parsing changed")

      cpu.gpu.parse([
        "sysfs|38|54|0|0",
        "meta|AMD Radeon RX 7900 XTX|amdgpu|",
        "status|ok"
      ].join("\n"))
      root.check(cpu.gpu.name === "AMD Radeon RX 7900 XTX"
        && cpu.gpu.driverName === "amdgpu",
        "AMD model or driver parsing changed")

      cpu.gpu.parse([
        "sysfs|29|48|0|0",
        "meta|Intel Arc A770|xe|",
        "status|ok"
      ].join("\n"))
      root.check(cpu.gpu.name === "Intel Arc A770"
        && cpu.gpu.driverName === "xe",
        "Intel model or driver parsing changed")
      const sample = (idle, ms, load, driver = "xe", slot = "00:02.0") => {
        cpu.gpu.parse("device|pci:0000:" + slot + "|sysfs|-1|-1|-1|-1|Intel|" + driver
          + "||card0||Intel|-1|-1|-1|-1|" + idle + "|" + ms + "|900|2500\nstatus|ok")
        root.check(cpu.gpu.utilization === load && cpu.gpu.defaultDevice.sharedMemory === (slot === "00:02.0"),
          "Intel load or shared memory: " + ms)
      }
      sample(0, 1000, -1)
      sample(1320, 2500, 12)
      sample(3000, 4000, 0)
      sample(3000, 5500, 100)
      sample(1, 7000, -1)
      sample(2, 17000, -1)
      sample(3, 18500, -1, "i915")
      sample(753, 20000, 50, "i915")
      cpu.gpu.parse("")
      sample(754, 21500, -1, "i915")
      cpu.gpu.acquire(); cpu.gpu.release()
      sample(755, 23000, -1, "i915")
      sample(756, 24500, -1, "i915", "04:00.0")

      cpu.gpu.parse([
        "device|pci:0000:03:00.0|sysfs|17|49|0|0|"
          + "AMD Ryzen 9 7950X Integrated Graphics|amdgpu|6.14.2|card0",
        "device|pci:0000:04:00.0|sysfs|73|61|4096|16384|"
          + "AMD Radeon RX 7900 XTX|amdgpu|6.14.2|card1",
        "status|ok"
      ].join("\n"))
      const dedicatedGpu = cpu.gpu.deviceForId("pci:0000:04:00.0")
      root.check(cpu.gpu.deviceCount === 2
        && cpu.gpu.defaultDevice === dedicatedGpu
        && cpu.gpu.utilization === 73
        && dedicatedGpu !== null
        && dedicatedGpu.name === "AMD Radeon RX 7900 XTX"
        && dedicatedGpu.utilization === 73
        && cpu.gpu.deviceForId("missing") === null,
        "multi-GPU inventory or stable device selection changed")
      cpu.gpu.parse("device|pci:0000:05:00.0|sysfs|99|80|0|0|"
        + "Incomplete GPU|xe||card2")
      root.check(cpu.gpu.probeFailed && cpu.gpu.deviceCount === 2
        && cpu.gpu.deviceForId("pci:0000:04:00.0") !== null,
        "incomplete GPU refresh replaced the last complete inventory")

      cpu.gpu.parse("sysfs|42|61|0|0\nstatus|ok")

      telemetry.thermal.parseDetailed("55|63|80|100|44|70|90|39")
      root.check(telemetry.thermal.temperatureFor("cpu") === 55
        && telemetry.thermal.temperatureFor("core") === 63
        && telemetry.thermal.temperatureFor("gpu") === 61
        && telemetry.thermal.temperatureFor("nvme") === 44
        && telemetry.thermal.temperatureFor("memory") === 39,
        "temperature source selection changed")
      root.check(telemetry.thermal.sourceLabel("core") === "Hottest CPU core"
        && telemetry.thermal.sourceAvailable("gpu")
        && !telemetry.thermal.sourceValid("unsafe"),
        "temperature source metadata changed")
      telemetry.thermal.acquire()
      root.check(cpu.gpu.consumers === 1,
        "thermal GPU lease did not start")
      telemetry.thermal.release()
      root.check(cpu.gpu.consumers === 0,
        "thermal GPU lease did not balance")

      telemetry.system.acquire("cpu")
      telemetry.system.release("cpu")
      root.check(telemetry.system.cpuConsumers === 0,
        "CPU lease did not balance")
      cpu.gpu.acquire()
      cpu.gpu.parse([
        "nvidia|12|45|256|8192",
        "meta|Fixture GPU|nvidia|1.0",
        "status|ok"
      ].join("\n"))
      cpu.gpu.parse("")
      root.check(cpu.gpu.probeFailed
        && cpu.gpu.name === "Fixture GPU"
        && cpu.gpu.utilization === 12,
        "failed GPU probe replaced the last complete summary sample")
      cpu.gpu.release()
      root.check(cpu.gpu.consumers === 0,
        "GPU lease did not balance")

      root.check(power.contractVersion === 1 && power.ready,
        "power-state contract is not ready")
      power.profiles = ["power-saver", "balanced", "performance"]
      power.profilesReady = true
      power.activeProfile = "balanced"
      root.check(power.profileAvailable
        && power.activeProfileLabel === "Balanced"
        && power.activeProfileShortName === "BAL",
        "power-profile state changed")
      root.check(!power.setProfile("invalid"),
        "power service accepted an unknown profile")

      console.log("core services smoke passed")
      Qt.quit()
    }
  }
}
