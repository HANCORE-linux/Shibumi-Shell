pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons as Commons
import qs.Ui as Ui
import "../hancore.shibumi.state/lib/presentation" as Presentation

Ui.BarWidget {
  id: root

  moduleName: "omarchy.clock"

  required property var clockService
  signal calendarRequested()
  property color contentColor: bar
    ? bar.foreground : Commons.Color.foreground
  readonly property var stateService: bar && bar.shell
    && typeof bar.shell.serviceFor === "function"
    ? bar.shell.serviceFor("hancore.shibumi.state") : null
  readonly property var clock: clockService
  readonly property date displayDate: clock ? clock.date : new Date()
  readonly property bool clock12h: setting("clock12h", false) === true
  readonly property string timeText: formatTime(displayDate)
  readonly property string tooltipText: Qt.formatDate(displayDate, "ddd, d MMMM yyyy")

  readonly property bool trim: !!(bar && bar.visualTokens && bar.visualTokens.inkSpacing)
  TextMetrics {
    id: metrics
    font.family: label.font.family
    font.pixelSize: label.font.pixelSize * 64
    font.letterSpacing: label.font.letterSpacing * 64
    text: root.trim ? label.text.replace(/\d/g, "0") : label.text
  }
  implicitWidth: bar && bar.vertical ? bar.barSize
    : trim ? metrics.tightBoundingRect.width / 64 : label.implicitWidth
  function lightTag() { return [0xF0954, tooltipText, timeText] }
  property var light: null
  property bool calendarOpen: false
  implicitHeight: light ? light.clock + 2 * light.clockPad : bar ? bar.barSize : 35

  function pad(value) {
    return Number(value) < 10 ? "0" + Number(value) : String(Number(value))
  }

  function formatTime(value) {
    if (!(value instanceof Date) || isNaN(value.getTime())) return "--:--"
    const hours = value.getHours()
    if (clock12h) {
      let displayHours = hours % 12
      if (displayHours === 0) displayHours = 12
      return displayHours + ":" + pad(value.getMinutes())
        + (hours < 12 ? " AM" : " PM")
    }
    return pad(hours) + ":" + pad(value.getMinutes())
  }

  function toggleFormat() {
    return stateService && typeof stateService.setWidgetSetting === "function"
      ? stateService.setWidgetSetting("G8", moduleName, "clock12h", !clock12h)
      : false
  }

  function openTimezoneMenu() {
    if (!bar || typeof bar.run !== "function") return false
    bar.run("omarchy-menu-timezone")
    return true
  }

  Loader {
    anchors.fill: parent
    active: !!root.light
    z: 1
    sourceComponent: Presentation.LightCell {
      id: face
      m: root.light
      open: root.calendarOpen
      Presentation.LightStroke {
        cell: face; track: true
        radius: m.radius
        rise: m.clock / 2 - radius
        progress: root.displayDate.getMinutes() / 60
      }
      Repeater {
        model: face.m.baselines.length
        delegate: Presentation.LightText {
          required property int index
          printed: face.m.paper
          centerY: face.m.clockPad + face.m.baselines[index]
          limit: face.m.logo
          text: index === 0 ? root.timeText.split(':')[0] : index === 1 ? root.pad(root.displayDate.getMinutes())
            : face.m.paper ? (index === 2 ? '日月火水木金土'[root.displayDate.getDay()] : '曜')
            : root.displayDate.toLocaleDateString(Qt.locale(), index === 2 ? 'ddd' : 'd')
          color: face.m.paper && (face.hovered || face.open) ? face.m.palette.accent
            : index < 2 ? face.m.palette.ink : face.m.palette.dim
          pixels: (index < 2 ? face.m.digits : face.m.date) * (face.m.paper ? face.m.zoom : 1)
          font.family: face.m.paper && index > 1 ? 'Noto Sans CJK JP' : root.bar.fontFamily
          font.weight: index < 2 ? Font.DemiBold : face.m.paper ? Font.Normal : Font.Medium
        }
      }
    }
  }
  Presentation.IconText {
    id: label
    visible: !root.light
    barText: true
    anchors.centerIn: parent
    anchors.alignWhenCentered: !root.trim
    anchors.horizontalCenterOffset: root.trim
      ? (width - root.implicitWidth) / 2 - metrics.tightBoundingRect.x / 64 : 0
    text: root.timeText
    horizontalAlignment: Text.AlignHCenter
    color: root.contentColor
    font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
    font.pixelSize: root.bar && "visualTokens" in root.bar
      && root.bar.visualTokens
      ? root.bar.visualTokens.labelSize : 12
    font.letterSpacing: 1
    renderType: Text.NativeRendering
  }

  Ui.WidgetButton {
    anchors.fill: parent
    bar: root.bar
    text: " "
    keepSpace: true
    horizontalMargin: 0
    verticalPadding: 0
    tooltipText: root.tooltipText
    onPressed: function(button) {
      if (button === Qt.RightButton) root.openTimezoneMenu()
      else if (root.bar?.vertical) root.calendarRequested()
      else root.toggleFormat()
    }
  }
}
