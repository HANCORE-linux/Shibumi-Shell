import QtQuick
import "../hancore.shibumi.bar/core" as Core
import "../hancore.shibumi.bar/styles/shibumi" as ShibumiStyle

Item {
  id: root
  width: 800
  height: 32

  QtObject {
    id: fakeBar
    property color urgent: "#ff3366"
  }

  QtObject {
    id: fakeService
    signal eventRaised(var event)
    signal cleared()
  }

  Core.GapLight {
    id: pulse
    mode: 9; vertical: true; playing: false
    tokens: ({family:'v3', ink:fakeBar.urgent, paper:fakeBar.urgent, hot:fakeBar.urgent, accent:fakeBar.urgent})
    islands: Array.from({length:20}, (_,i) => ({start:i*60, end:i*60+40}))
  }
  ShibumiStyle.ReactorEventLayer {
    id: renderer
    anchors.fill: parent
    bar: fakeBar
    service: fakeService
    screenName: "DP-1"
    runs: [
      { x: 0, width: 180 },
      { x: 390, width: 40 },
      { x: 620, width: 180 }
    ]
  }

  function fail(message) {
    console.error("reactor-renderer-regression:", message)
    Qt.exit(1)
  }

  Component.onCompleted: {
    const half = Math.PI*13+10
    if (pulse.path.tiles.length !== 20 || Math.abs(pulse.path.tiles[19].offset-19*(half+20)) > .001
        || Math.abs(pulse.travel*760-20*half-380) > .001 || pulse.cycle !== pulse.travel+1.5)
      return fail('Pulse lost a ring or a gap beyond the twelfth island')
    pulse.islands = pulse.islands.slice(0,2)
    if (pulse.travel !== 1.1) return fail('short pulse')
    pulse.mode = 10
    if (pulse.cycle !== 4.9 || pulse.path.tiles[0].start >= 0 || pulse.path.tiles[1].size <= 40)
      return fail('Pulse 2 lost its pause or clipped its end caps')
    pulse.mode = 9
    pulse.islands = pulse.islands.slice(0,1)
    if (pulse.visible || pulse.path.tiles.length) return fail('single island pulse')
    if (!renderer.active || !renderer.accepts({ screen: "DP-1" })
        || renderer.accepts({ screen: "DP-2" }))
      return fail("screen filtering changed")

    fakeService.eventRaised({
      serial: 1, kind: "text", left: "OTHER", right: "SCREEN",
      profile: "short", screen: "DP-2"
    })
    if (renderer.pulses.length !== 0)
      return fail("foreign-screen event was accepted")

    fakeService.eventRaised({
      serial: 2, kind: "text", left: "LOCAL", right: "SCREEN",
      profile: "quote", screen: "DP-1",
      choices: [
        {
          quote: "THIS QUOTE IS FAR TOO LONG TO FIT IN THE AVAILABLE GAP AS A READABLE TWO LINE MESSAGE AND MUST BE SKIPPED",
          author: "TOO LONG"
        },
        { quote: "FIT", author: "OK" }
      ]
    })
    if (renderer.pulses.length !== 1 || !renderer.pulses[0].quote
        || renderer.pulses[0].life !== 12600)
      return fail("local quote event was not normalized")

  }

  Timer {
    interval: 250
    running: true
    onTriggered: {
      if (!renderer.pulses[0].grid
          || renderer.pulses[0].grid.selectedQuote !== "FIT"
          || renderer.pulses[0].grid.selectedAuthor !== "-OK")
        return root.fail("quote fit did not skip an oversized candidate")
      fakeService.cleared()
      if (renderer.pulses.length !== 0)
        return root.fail("renderer clear did not release pulses")
      console.log("reactor renderer regression passed")
      Qt.exit(0)
    }
  }
}
