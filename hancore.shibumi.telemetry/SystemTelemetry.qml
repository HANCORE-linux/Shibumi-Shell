import QtQuick
import Quickshell
import Quickshell.Io
import "." as Local

Scope {
  id: root

  property int cpuConsumers: 0
  property int memoryConsumers: 0
  property int cpuPanelConsumers: 0
  property string cpuModel: ""
  property int cpuCores: 0
  property real clockMHz: 0
  property int uptimeMinutes: -1
  property var threadUsage: []
  property var previousThreads: ({})
  property int memoryPanelConsumers: 0
  property bool memoryHardwareRead: false
  property bool memoryHardwareReady: false
  property string memoryType: ""
  property string memorySpeed: ""
  readonly property string memoryHardwareInfo: memorySpeed ? memoryType + " · " + memorySpeed : ""
  readonly property bool active: cpuConsumers > 0 || memoryConsumers > 0 || cpuPanelConsumers > 0
  readonly property int intervalMs: 2000

  property int cpuPercent: 0
  property var cpuHistory: []
  readonly property int cpuMaxSamples: 600000 / intervalMs
  property real previousCpuIdle: -1
  property real previousCpuTotal: -1

  property int memTotalMiB: 0
  property int memAvailableMiB: 0
  property int memFreeMiB: 0
  property int memBuffersMiB: 0
  property int memCachedMiB: 0
  property int swapTotalMiB: -1
  property int swapUsedMiB: -1
  property bool memorySampleReady: false
  property bool sweepOwnerActive: true
  readonly property bool memorySweepRunning: Local.MemorySweep.busy
  readonly property string memorySweepError: Local.MemorySweep.error
  readonly property real memorySweepBeforeMiB: Local.MemorySweep.beforeMiB
  readonly property real memorySweepAfterMiB: Local.MemorySweep.afterMiB
  onSweepOwnerActiveChanged: if (!sweepOwnerActive) Local.MemorySweep.release(root)
  Component.onDestruction: Local.MemorySweep.release(root)
  readonly property int memUsedMiB: Math.max(0, memTotalMiB - memAvailableMiB)
  readonly property int memPercent: memTotalMiB > 0
    ? Math.max(0, Math.min(100, Math.round(memUsedMiB / memTotalMiB * 100)))
    : 0
  readonly property real memUsedGiB: memUsedMiB / 1024
  readonly property real memTotalGiB: memTotalMiB / 1024

  function acquire(kind) {
    if (kind === "cpu") {
      cpuConsumers++
      if (cpuConsumers === 1) cpuFile.reload()
    } else if (kind === "memory") {
      memoryConsumers++
      if (memoryConsumers === 1) memoryFile.reload()
    } else if (kind === "memoryPanel") {
      memoryPanelConsumers++
      if (!memoryHardwareRead) { memoryHardwareRead = true; memoryHardwareFile.text() }
    } else if (kind === "cpuPanel") {
      if (++cpuPanelConsumers === 1) {
        // Lazy FileViews start async reads on text(), not on reload() alone.
        refreshDetails()
        // Seed the deltas from the widget's last read, without taking a sample.
        parseThreads(cpuFile.text())
      }
    }
  }

  function release(kind) {
    if (kind === "cpu") cpuConsumers = Math.max(0, cpuConsumers - 1)
    else if (kind === "memory") memoryConsumers = Math.max(0, memoryConsumers - 1)
    else if (kind === "memoryPanel") memoryPanelConsumers = Math.max(0, memoryPanelConsumers - 1)
    else if (kind === "cpuPanel" && cpuPanelConsumers > 0) {
      cpuPanelConsumers--
      if (!cpuPanelConsumers) {
        previousThreads = ({})
        threadUsage = []
      }
    }
  }

  function counters(line) {
    // Guest times are already included in user/nice.
    const fields = line.trim().split(/\s+/, 9)
    if (fields.length < 8) return null
    const idle = Number(fields[4]) + Number(fields[5])
    let total = 0
    for (let i = 1; i < fields.length; i++) total += Number(fields[i])
    return total > 0 && isFinite(total) ? { idle, total } : null
  }

  function parseThreads(text) {
    const next = {}, usage = []
    for (const line of text.split("\n")) {
      const match = /^(cpu\d+)\s/.exec(line)
      if (!match) continue
      const id = match[1], last = previousThreads[id], sample = counters(line)
      next[id] = sample
      const valid = last && sample && sample.total > last.total && sample.idle >= last.idle
      usage.push(valid ? Math.max(0, 1 - (sample.idle - last.idle) / (sample.total - last.total)) : -1)
    }
    previousThreads = next
    threadUsage = usage
  }

  function parseCpu(text) {
    if (cpuPanelConsumers > 0) parseThreads(text)
    if (!text.startsWith("cpu ")) return
    const sample = counters(text.split("\n", 1)[0])
    if (!sample) return
    const { idle, total } = sample

    if (previousCpuTotal >= 0 && total > previousCpuTotal) {
      const totalDelta = total - previousCpuTotal
      const idleDelta = idle - previousCpuIdle
      const busy = totalDelta > 0
        ? Math.round((totalDelta - idleDelta) / totalDelta * 100)
        : 0
      cpuPercent = Math.max(0, Math.min(100, busy))

      const history = cpuHistory.slice(1 - cpuMaxSamples)
      history.push(cpuPercent / 100)
      cpuHistory = history
    }

    previousCpuIdle = idle
    previousCpuTotal = total
  }

  function parseMemory(text) {
    let total = 0
    let available = -1
    let free = 0
    let buffers = 0
    let cached = 0
    let swap = -1, swapFree = -1
    const lines = String(text || "").split("\n")
    for (let i = 0; i < lines.length; i++) {
      const parts = lines[i].trim().split(/\s+/)
      if (parts.length < 2) continue
      const value = parseInt(parts[1])
      if (isNaN(value)) continue
      if (parts[0] === "MemTotal:") total = value
      else if (parts[0] === "MemAvailable:") available = value
      else if (parts[0] === "MemFree:") free = value
      else if (parts[0] === "Buffers:") buffers = value
      else if (parts[0] === "Cached:") cached = value
      else if (parts[0] === "SwapTotal:") swap = value
      else if (parts[0] === "SwapFree:") swapFree = value
    }
    if (total > 0) {
      memTotalMiB = Math.round(total / 1024)
      memAvailableMiB = Math.round(Math.max(0, available) / 1024)
      memFreeMiB = Math.round(free / 1024)
      memBuffersMiB = Math.round(buffers / 1024)
      memCachedMiB = Math.round(cached / 1024)
      const validSwap = swapFree >= 0 && swapFree <= swap
      swapTotalMiB = validSwap ? Math.round(swap / 1024) : -1
      swapUsedMiB = validSwap ? Math.round((swap - swapFree) / 1024) : -1
    }
    memorySampleReady = total > 0 && available >= 0 && available <= total
  }

  function readMemoryNow() {
    // Drain an older read before requesting the action's fresh snapshot.
    memoryFile.waitForJob()
    memorySampleReady = false
    memoryFile.reload()
    memoryFile.waitForJob()
    return memorySampleReady
  }

  function clearMemorySweepResult() {
    Local.MemorySweep.clearResult()
  }

  function startMemorySweep(pageCache, compact) {
    if (!sweepOwnerActive || memorySweepRunning || typeof pageCache !== "boolean"
        || typeof compact !== "boolean" || !(pageCache || compact)) return false
    clearMemorySweepResult()
    if (!readMemoryNow()) {
      Local.MemorySweep.error = "Could not read fresh memory data"
      return false
    }
    const steps = ["status=0"]
    if (pageCache) steps.push("sync && echo 3 > /proc/sys/vm/drop_caches || status=1")
    if (compact) steps.push("echo 1 > /proc/sys/vm/compact_memory || status=1")
    steps.push("exit \"$status\"")
    return Local.MemorySweep.start(root,
      ["pkexec", "/bin/sh", "-c", steps.join("; ")], memAvailableMiB)
  }

  function parseMemoryHardware(text) {
    memoryType = ""
    memorySpeed = ""
    const input = String(text || "")
    if (input.length > 131072) return
    // systemd's internal udev database: accept only these E: properties.
    const modules = {}
    for (const line of input.split("\n")) {
      const match = /^E:MEMORY_DEVICE_(\d+)_(SIZE|TYPE|CONFIGURED_SPEED_MTS|SPEED_MTS)=(.*)$/.exec(line)
      if (!match) continue
      const index = Number(match[1])
      if (index >= 256) return
      if (!modules[index]) modules[index] = {}
      if (modules[index][match[2]] !== undefined) return
      modules[index][match[2]] = match[3]
    }
    function positive(value) {
      const number = Number(value)
      return /^\d+$/.test(value || "") && Number.isSafeInteger(number) && number > 0 ? number : 0
    }
    let type = "", speed = Infinity
    for (const index of Object.keys(modules).sort((a, b) => Number(a) - Number(b))) {
      const module = modules[index]
      if (!positive(module.SIZE)) continue
      if (!type) {
        type = String(module.TYPE || "").trim()
        if (!/^[A-Za-z][A-Za-z0-9 ()-]{0,31}$/.test(type) || /^(Unknown|Other|Not Specified)$/i.test(type)) return
      }
      const rate = positive(module.CONFIGURED_SPEED_MTS) || positive(module.SPEED_MTS)
      if (!rate) return
      speed = Math.min(speed, rate)
    }
    if (type && isFinite(speed)) {
      memoryType = type
      memorySpeed = speed + " MT/s"
    }
  }

  function parseCpuModel(text) {
    const match = /^(?:model name|Hardware)\s*:\s*([^\r\n]{1,256})/m.exec(text)
    cpuModel = match ? match[1].replace(/\((R|TM)\)/gi, "").replace(/^\d+\w+ Gen\s+/, "")
      .replace(/^(?:AMD|Intel)\s+/i, "")
      .replace(/\s+(?:\d+-Core Processor|Processor|@|with Radeon|w\/ Radeon).*$/i, "")
      .replace(/\bCPU\b/g, "").replace(/\s+/g, " ").trim() : ""
    const cores = new Set()
    let fastest = 0
    for (const block of text.split("\n\n")) {
      const core = /^core id\s*:\s*(\d+)/m.exec(block)
      const socket = /^physical id\s*:\s*(\d+)/m.exec(block)
      if (core) cores.add((socket ? socket[1] : "0") + ":" + core[1])
      const rate = /^cpu MHz\s*:\s*([\d.]+)/m.exec(block)
      if (rate && isFinite(Number(rate[1]))) fastest = Math.max(fastest, Number(rate[1]))
    }
    const packageCores = /^cpu cores\s*:\s*(\d+)/m.exec(text)
    cpuCores = cores.size || (packageCores ? Number(packageCores[1]) : 0)
    clockMHz = fastest
  }

  function refreshDetails() {
    modelFile.reload(); modelFile.text()
    uptimeFile.reload(); uptimeFile.text()
  }

  function refresh() {
    if (cpuPanelConsumers > 0) refreshDetails()
    if (cpuConsumers > 0 || cpuPanelConsumers > 0) cpuFile.reload()
    if (memoryConsumers > 0) memoryFile.reload()
  }

  FileView {
    id: cpuFile
    path: "/proc/stat"
    printErrors: false
    onLoaded: root.parseCpu(text())
    onLoadFailed: if (root.cpuPanelConsumers > 0) root.parseThreads("")
  }

  FileView {
    id: memoryFile
    path: "/proc/meminfo"
    printErrors: false
    onLoaded: root.parseMemory(text())
    onLoadFailed: root.memorySampleReady = false
  }

  FileView {
    id: memoryHardwareFile
    path: "/run/udev/data/+dmi:id"
    preload: false
    printErrors: false
    onLoaded: { root.parseMemoryHardware(text()); root.memoryHardwareReady = true }
    onLoadFailed: { root.parseMemoryHardware(""); root.memoryHardwareReady = true }
  }

  FileView {
    id: modelFile
    path: "/proc/cpuinfo"
    preload: false
    printErrors: false
    onLoaded: if (root.cpuPanelConsumers > 0) root.parseCpuModel(text())
    onLoadFailed: root.parseCpuModel("")
  }
  FileView {
    id: uptimeFile
    path: "/proc/uptime"
    preload: false
    printErrors: false
    onLoaded: {
      const seconds = parseFloat(text())
      root.uptimeMinutes = seconds >= 0 && isFinite(seconds) ? Math.floor(seconds / 60) : -1
    }
    onLoadFailed: root.uptimeMinutes = -1
  }

  Timer {
    interval: root.intervalMs
    running: root.active
    repeat: true
    onTriggered: root.refresh()
  }
}
