#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tokens=hancore.shibumi.bar/styles/shibumi/VisualTokens.qml
grep -Fq 'Qt.createComponent("../../core/BlurProbe.qml")' "$tokens"
grep -Fq 'Qt.createComponent("Quickshell", "Region")' "$tokens"
d=$(mktemp -d); trap 'rm -rf -- "$d"' EXIT
mkdir -p "$d"/{bin,styles/shibumi,core,home,run}; chmod 700 "$d/run"
mkdir "$d/styles/light"
cp hancore.shibumi.bar/styles/light/{VisualTokens.qml,Paper.js,Islands.qml,island.frag.qsb} "$d/styles/light/"
cp -r "${OMARCHY_PATH:-/usr/share/omarchy}"/shell/{Commons,Ui} "$d/"
cp "$tokens" "${tokens%/*}/RunChrome.qml" "$d/styles/shibumi/"
cp hancore.shibumi.bar/core/{BlurProbe.qml,ShellStyles.js,GapLight.qml,gap.frag.qsb} "$d/core/"
printf '%s\n' '#!/bin/sh' '[ "$3" = decoration:blur:enabled ] || exit 1' \
  'v=true; mkdir "$HOME/first" 2>/dev/null && v=false; echo "{\"option\":\"$3\",\"bool\":$v}"' > "$d/bin/hyprctl"
printf '%s\n' '#!/bin/sh' '[ "$5 $6" = "--spans 0-1" ] || exit 1' 'case $1 in top) echo "$3";; bottom) echo "$4";; left) echo mist;; esac' > "$d/bin/omarchy-bar-text-color"
chmod +x "$d/bin/"*
cp hancore.shibumi.bar/core/ClearBar.qml "$d/core/"
cat > "$d/shell.qml" <<'QML'
import QtQuick
import Quickshell
import Quickshell.Wayland
import "core" as Core
import "styles/shibumi" as S
import "styles/light" as Light
ShellRoot {
  FloatingWindow {
    id: win
    implicitWidth: 400; implicitHeight: 40
    property var barConfig: ({background: "glassy"})
    property var visualTokens: tokens
    property var shell: ({ serviceFor: () => state })
    property string position: "top"
    property real connectedPanelReveal: 0
    property string connectedPanelScreenName: 'test'
    property real connectedPanelX: 200
    property color background: tokens.plate
    property color urgent: tokens.accent
    QtObject {
      id: state
      property var config: ({presentation: {frost: true, shadow: true}})
      property color selectedColor: "blue"
      function paletteColor(key) { return selectedColor }
    }
    Light.VisualTokens { id: tokens; bar: win }
    property int barSize: 32; property string home: Quickshell.env('HOME')
    Core.ClearBar { id: clearBar; bar: win; active: tokens.clearRequested }
    Timer {
      id: answers; interval: 25; repeat: true
      property var theme
      property string previous
      onTriggered: {
        if (clearBar.answer === previous) return
        previous = clearBar.answer
        const signs = clearBar.item, [ink, paper] = theme
        if (!Qt.colorEqual(tokens.ink, ink) || !Qt.colorEqual(tokens.paper, paper)
            || !Qt.colorEqual(tokens.panelFill, win.background) || signs.shellFill.a) return Qt.exit(24)
        if (win.position === 'top') {
          if (!Qt.colorEqual(signs.ink, ink) || clearBar.mist || !clearBar.answer) return Qt.exit(25)
          win.position = 'bottom'
        } else if (win.position === 'bottom') {
          if (!Qt.colorEqual(signs.ink, paper) || !Qt.colorEqual(signs.paper, ink)) return Qt.exit(26)
          win.position = 'left'
          if (!signs.inverted || clearBar.mist) return Qt.exit(29)
        } else {
          if (!clearBar.mist || !Qt.colorEqual(signs.ink, ink)) return Qt.exit(27)
          stop(); win.barConfig = {background:'glassy'}
          if (tokens.clearRequested || !tokens.glassRequested) return Qt.exit(28)
          win.barConfig = {background:'none'}; state.config = {v3LightForm:'floating'}; floating.start()
        }
      }
    }
    Light.Islands {
      id: side
      width: tokens.bw; height: 100; offset: 0; onRight: false; hidden: false
      readonly property var runsForTest: [{slot:0,top:10,bottom:40,key:'a'}, {slot:1,top:60,bottom:90,key:'b'}]
      m: ({sheets:{runs:runsForTest,shown:runsForTest,cells:{}}, joins:{b:0}, arcs:{}, source:()=>'',
        palette:{stateService:state,glass:true,updateBlur:()=>{},pillBorderWidth:1,shellFill:'white',
          islandBorder:'black',track:'black',core:'black'}})
    }
    Timer {
      id: floating; interval: 500
      onTriggered: {
        if (!side.children[0].edge.z || side.halfPlate !== 16) return Qt.exit(17)
        console.log("Glass regression passed"); Qt.quit()
      }
    }
    S.RunChrome {
      id: chrome
      bar: win; width: 400; height: 32; screenName: 'test'
      runs: [{x: 0, width: 150}, {x: 180, width: 220}]
    }
    Timer {
      property bool refreshed: false
      interval: 25; running: true; repeat: true
      onTriggered: {
        if (tokens.blurProbe) return
        if (!refreshed && !tokens.glass && !win.BackgroundEffect.blurRegion) { refreshed = true; tokens.refreshBlur(); return }
        if (!refreshed || !tokens.glass) return Qt.exit(5)
        stop()
        function near(c, a) { return Math.abs(c.a - a) < 0.005 }
        const parts = win.BackgroundEffect.blurRegion?.regions
        if (parts?.length !== 60 || parts[0].x + parts[0].width >= parts[30].x || !near(chrome.shellFill, 0.55)
            || !near(tokens.panelFill, 0.75) || tokens.glassLabelAlpha !== 0.92) return Qt.exit(1)
        state.config = {presentation:{shellStyle:'light'}}
        const tile = side.children[0]
        if (!side.joined || tile.edge.z || tile.rail.a === 0) return Qt.exit(16)
        if (tokens.bw < 32 || tokens.cardInset - tokens.bw !== 10) return Qt.exit(18)
        for (const width of [32,34,36]) {
          side.width = width
          if (2*tile.halfWidth !== width || side.blurRows[0].width !== width) return Qt.exit(19)
        }
        state.selectedColor = tokens.plate
        if (Qt.colorEqual(tokens.tag.sign, tokens.plate) || !near(tokens.mark, tokens.dark ? .16 : .13)) return Qt.exit(13)
        state.selectedColor = tokens.dark ? 'white' : 'black'
        if (!Qt.colorEqual(tokens.tag.sign, state.selectedColor)
            || !Qt.colorEqual(tokens.tag.markedSign, state.selectedColor)) return Qt.exit(14)
        for (const v3PaperColor of ['', 'light', 'dark']) {
          for (const v3Border of [false,true]) for (const v3PanelBorder of [false,true]) {
            for (const shellStyle of ['light','paper']) {
              state.config = {presentation:{shellStyle,v3Border,v3PanelBorder}, v3PaperColor}
              if (tokens.panelBorderWidth !== Number(shellStyle === 'light' && v3PanelBorder)) return Qt.exit(31)
              if (tokens.hostedPanelBorderWidth !== Number(shellStyle === 'paper' ? v3Border : v3PanelBorder)) return Qt.exit(30)
            }
          }
          state.config = {presentation:{shellStyle:'paper'}, v3PaperColor}
          if (!tokens.glass || tokens.castShadow || tokens.glassLabelAlpha !== .92 || tokens.mark.a > .161
              || !near(tokens.plateFill, .55) || !near(tokens.cardFill, .75)) return Qt.exit(11)
        }
        state.config = {presentation:{shellStyle:'paper'}, v3PaperColor:'dark'}
        state.selectedColor = '#df8087'
        const accent = tokens.accent, thread = tokens.cord, palette = tokens.steps.text(state.selectedColor)
        state.config = {presentation:{shellStyle:'light'}, v3FrameColor:'color01'}
        const frame = tokens.frame
        state.selectedColor = tokens.dark ? 'white' : 'black'
        if (tokens.frame.strength > .75 || !(tokens.frame.flash >= .9)) return Qt.exit(31)
        state.selectedColor = '#df8087'
        state.config = {presentation: {shellStyle: "notch", frost: true}}
        if (Array.from(parts).filter(p => p.width > 0).length !== 32
            || chrome.blurRows[0].x >= chrome.blurRows[31].x) return Qt.exit(2)
        win.position = "bottom"
        if (chrome.blurRows[0].y !== 31) return Qt.exit(3)
        win.barConfig = {background: "none"}
        if (tokens.glass || tokens.blurProbe || win.BackgroundEffect.blurRegion
            || !near(chrome.shellFill, 0.94) || !near(tokens.barBackground, 0.94)
            || !near(tokens.panelFill, 0.94)) return Qt.exit(4)
        state.config = {presentation:{shellStyle:'light'}, v3FrameColor:'color01'}
        if (!Qt.colorEqual(tokens.frame.lit, frame.lit) || !Qt.colorEqual(tokens.frame.rail, frame.rail)
            || tokens.frame.strength !== frame.strength) return Qt.exit(15)
        state.config = {presentation: {shellStyle: "fit"}}
        if (!tokens.v2ShadowEnabled || tokens.shadowEnabled) return Qt.exit(6)
        state.config = {presentation: {shellStyle: "fit", v2Shadow: false, shadow: true}}
        if (tokens.v2ShadowEnabled || !tokens.shadowEnabled) return Qt.exit(7)
        state.config = {presentation:{shellStyle:'paper'}, v3PaperColor:'dark'}
        if (tokens.tag || !Qt.colorEqual(tokens.mark, tokens.track)
            || !Qt.colorEqual(tokens.accent, accent) || !Qt.colorEqual(tokens.cord, thread)
            || !Qt.colorEqual(tokens.steps.text(state.selectedColor), palette)) return Qt.exit(12)
        const theme = tokens.ink
        for (const [v3PaperColor, plate, ink] of [['light','#ece6d8','#23272a'], ['dark','#1b1f21','#e6e1d3']]) {
          state.selectedColor = plate
          state.config = {presentation:{shellStyle:'paper'}, v3PaperColor}
          if (!Qt.colorEqual(tokens.plate, plate) || !Qt.colorEqual(tokens.ink, ink)
              || Qt.colorEqual(tokens.accent, plate) || Qt.colorEqual(tokens.cord, plate)
              || !tokens.paperLift || tokens.fillIdle.a !== 1) return Qt.exit(8)
          state.config = {presentation:{shellStyle:'light'}, v3PaperColor}
          if (tokens.paperLift || !Qt.colorEqual(tokens.ink, theme)) return Qt.exit(9)
        }
        state.config = {presentation:{shellStyle:'paper'}}
        if (tokens.paperLift || !Qt.colorEqual(tokens.ink, theme)) return Qt.exit(10)
        state.config = {presentation:{shellStyle:'full',v2Border:true}}
        for (const pos of ['top','bottom']) for (const reveal of [0,.5,1]) {
          win.position = pos; win.connectedPanelReveal = reveal
          const rows = Array.from(chrome.children).filter(r => r.visible && r.width > 100 && r.height <= 1)
          if (rows.length !== (reveal ? 2 : 1) || rows.some(r => r.opacity !== .5 || Math.abs(r.height*chrome.Window.window.devicePixelRatio-1) > .001
              || (pos === 'top' ? r.y+r.height !== chrome.height : r.y !== 0))) return Qt.exit(20)
        }
        if (tokens.clearRequested !== false) return Qt.exit(21)
        state.config = {clearBar:true, presentation:{shellStyle:'paper'}}
        if (tokens.clearRequested || !tokens.shellFill.a) return Qt.exit(22)
        win.position = 'top'; state.config = {clearBar:true, presentation:{shellStyle:'light'}}
        if (!tokens.clearRequested) return Qt.exit(23)
        answers.theme = [tokens.ink, tokens.paper]; answers.start()
      }
    }
  }
}
QML
env -i LANG=C.UTF-8 HOME="$d/home" XDG_RUNTIME_DIR="$d/run" PATH="$d/bin:/usr/bin" \
  QT_QPA_PLATFORM=offscreen QT_SCALE_FACTOR=1.6 QT_QUICK_BACKEND=software timeout 8 qs -n -p "$d" --no-color 2>&1 | tee "$d/log"
grep -q 'Glass regression passed' "$d/log"
