pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "network" as Network
import "network/NetworkTelemetryModel.js" as TelemetryModel

ShellRoot {
  id: root

  property int phase: 0
  property int ticks: 0
  property string fixturePath:
    Qt.resolvedUrl("fixtures/network-telemetry-fixture.py")
      .toString().replace(/^file:\/\//, "")
  property string fixtureCounterPath:
    Qt.resolvedUrl("fixtures/network-telemetry-rate-invocations")
      .toString().replace(/^file:\/\//, "")

  property int lightStep: 0
  function lightProof() {
    const impl = Array.from(telemetry.resources).find(o => "lastFullAt" in o)
    const poll = Array.from(telemetry.resources).find(o => "interval" in o && o.interval === telemetry.pollIntervalMs)
    const expected = [1, 2, 3, 4, 5, 7, 9, 11]
    for (const bad of [-1, 1.5, "1", 9007199254740992]) {
      if (TelemetryModel.parseLine(JSON.stringify({schemaVersion: 1, event: "counters", sequence: 1,
          counters: {rxBytes: bad, txBytes: 0, sampleMonotonicMs: 1}})).ok) return root.fail("invalid light counter admitted")
    }
    if (lightStep === 8) {
      if (!telemetry.workerRunning) return
      telemetry.release(owner); lightStep++; root.ticks = 0; return
    }
    if (lightStep === 9) {
      if (telemetry.workerRunning || root.ticks < 20) return
      if (telemetry.available || impl.retryFull || impl.awaitingExit) return root.fail("cancelled light retry survived")
      telemetry.active = false; console.log("network telemetry rate boundary regression passed"); Qt.exit(0); return
    }
    const s = telemetry.connectionSnapshot, n = expected[lightStep]
    if (!s || s.sampleMonotonicMs !== n * 1000) return
    if (s.rxBytes !== n * 1000 || s.txBytes !== n * 2000
        || s.downloadBytesPerSecond !== ([1, 3, 7, 9, 11].indexOf(n) >= 0 ? 0 : 1000)
        || "fence" in s) return root.fail("light/full published sequence or baseline differs")
    console.log("461_LIGHT_SAMPLE", n, s.rxBytes, s.txBytes, s.downloadBytesPerSecond)
    lightStep++; root.ticks = 0
    telemetry._metadataDemand = lightStep === 3
    if (lightStep === 4) impl.lastFullAt = Date.now() - 60000
    if (lightStep === 2) telemetry.requestRefresh(); else poll.triggered()
  }

  function fail(message) {
    console.error("network-telemetry-rate-boundary-regression:", message)
    Qt.exit(1)
  }

  QtObject {
    id: fakeLiveness
    property bool serviceUsable: true
    property real generation: 1
  }

  QtObject {
    id: fakeDevice
    property string typeToken: "wired"
    property string name: "eth0"
    property string address: "02:00:00:00:00:07"
    property bool connected: true
    property string stateToken: "connected"
    property bool managed: true
    property bool autoconnect: true
  }

  QtObject {
    id: fakeBackend
    property bool backendAvailable: true
    property bool wifiEnabled: true
    property bool wifiHardwareEnabled: true
    property string connectivity: "full"
    property var devices: [fakeDevice]
  }

  Item { id: owner }

  Network.NetworkTelemetry {
    id: telemetry
    active: true
    nativeLiveness: fakeLiveness
    commandOverride: [
      "/usr/bin/python3", root.fixturePath, root.fixtureCounterPath,
      "rate-boundary"
    ]
    pollIntervalMs: 100000
    refreshTimeoutMs: 1000
  }

  Network.NetworkBackendAdapter {
    id: adapter
    active: true
    backendOverride: fakeBackend
    nativeLiveness: fakeLiveness
    networkTelemetry: telemetry
  }

  Timer {
    interval: 25
    repeat: true
    running: true
    onTriggered: {
      root.ticks++
      if (root.ticks > 100)
        return root.fail("throughput boundary test timed out")

      if (root.phase === 5) { root.lightProof(); return }
      if (root.phase === 0) {
        if (!telemetry.authorized) return
        if (!telemetry.acquire(owner))
          return root.fail("rate-boundary owner could not acquire")
        root.phase = 1
        root.ticks = 0
        return
      }

      if (root.phase === 1) {
        const sample = telemetry.connectionSnapshot
        if (!sample || sample.sampleMonotonicMs !== 1000) return
        if (!telemetry.requestRefresh())
          return root.fail("safe maximum sample did not start")
        root.phase = 2
        root.ticks = 0
        return
      }

      if (root.phase === 2) {
        const sample = telemetry.connectionSnapshot
        if (!sample || sample.sampleMonotonicMs !== 2000) return
        if (sample.downloadBytesPerSecond !== TelemetryModel.MaxSafeInteger
            || !adapter.networkTelemetryAvailable
            || adapter.throughputSnapshot.downloadBytesPerSecond
              !== TelemetryModel.MaxSafeInteger)
          return root.fail("safe maximum throughput was rejected")
        if (!telemetry.requestRefresh())
          return root.fail("counter reset sample did not start")
        root.phase = 3
        root.ticks = 0
        return
      }

      if (root.phase === 3) {
        const sample = telemetry.connectionSnapshot
        if (!sample || sample.sampleMonotonicMs !== 3000) return
        if (sample.downloadBytesPerSecond !== 0)
          return root.fail("counter reset produced a negative rate")
        if (!telemetry.requestRefresh())
          return root.fail("oversized throughput sample did not start")
        root.phase = 4
        root.ticks = 0
        return
      }

      if (telemetry.workerRunning) return
      if (telemetry.phase !== "error"
          || telemetry.errorCode !== "invalid-identity"
          || telemetry.telemetrySnapshot !== null
          || adapter.networkTelemetryAvailable
          || adapter.throughputSnapshot !== null)
        return root.fail("oversized throughput crossed a public boundary")
      telemetry.release(owner)
      telemetry.commandOverride = ["/usr/bin/python3", root.fixturePath, root.fixtureCounterPath + "-light", "light"]
      if (!telemetry.acquire(owner)) return root.fail("light owner could not acquire")
      root.phase = 5; root.ticks = 0
    }
  }
}
