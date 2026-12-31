pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons as Commons
import "../../core/ShellStyles.js" as Styles
import "../../core" as Core

Item {
  id: root

  required property var bar
  // Settings can instantiate the bar's shader without importing a sibling plugin.
  readonly property Component gapPreview: Core.GapLight {
    tokens: root
    preview: true
    mode: parent?.effect ?? 0
    playing: !!parent?.moving
    islands: [{start:0,end:width*.33},{start:width*.67,end:width}]
  }
  readonly property var stateService: bar && bar.shell
    && typeof bar.shell.serviceFor === "function"
    ? bar.shell.serviceFor("hancore.shibumi.state") : null
  readonly property var presentation: stateService && stateService.config
    ? stateService.config.presentation || ({}) : ({})
  readonly property var styleInfo: Styles.lookup(presentation.shellStyle)
  readonly property string shellStyle: styleInfo ? presentation.shellStyle : "shibumi"
  readonly property string family: styleInfo?.family || "v1"
  readonly property bool connectedPanels: styleInfo?.connected === true
  readonly property bool v2Shell: family === "v2"

  readonly property string fontFamily: Commons.Style.font.family
  readonly property int barHeight: Commons.Style.space(shellStyle === "full" ? 28 : v2Shell ? 33 : 35)
  readonly property int exclusiveHeight: shellStyle === "full" ? barHeight : Commons.Style.space(v2Shell ? 36 : 38)
  readonly property int islandHeight: Commons.Style.space(32)
  readonly property int islandInsetX: Commons.Style.space(5)
  readonly property int islandContentInsetX: Commons.Style.space(4)
  readonly property int islandOffsetY: Commons.Style.space(3)
  readonly property int slotHeight: Commons.Style.space(28)
  readonly property int pillHeight: Commons.Style.space(24)
  readonly property int pillRadius: Commons.Style.space(
    presentation.radius === "small" ? 6 : 12)
  readonly property int islandRadius: Commons.Style.space(
    presentation.radius === "small" ? (v2Shell ? 8 : 10) : 16)
  readonly property int tileRadius: v2Shell || family === 'v3'
    ? Commons.Style.space(10)
    : Math.max(1, pillRadius - Commons.Style.space(2))
  readonly property bool inkSpacing: v2Shell && !!bar && !bar.vertical
  readonly property int pillPaddingX: Commons.Style.space(inkSpacing ? 11 : 9)
  readonly property int iconGap: Commons.Style.space(12)
  readonly property int textGap: Commons.Style.space(10)
  readonly property int labelSize: Commons.Style.font.body
  readonly property int captionSize: Commons.Style.font.caption
  readonly property int iconSize: Commons.Style.space(15)
  readonly property int contentGap: Commons.Style.space(5)
  readonly property int compactGap: Commons.Style.space(4)
  readonly property int groupGap: Commons.Style.space(6)
  readonly property int splitGap: inkSpacing ? 2 * textGap + 1 - groupGap : Commons.Style.space(16)
  readonly property int tooltipRadius: Commons.Style.space(6)
  readonly property int tooltipPaddingX: Commons.Style.space(10)
  readonly property int tooltipPaddingY: Commons.Style.space(4)
  readonly property int widgetFadeDuration: 140
  readonly property int geometryDuration: 160
  readonly property int colorDuration: 160
  readonly property int invalidDropDuration: 230
  readonly property int returnCleanupDuration: 240
  // V2 notch contract: 14px shoulder flowing directly from the screen edge.
  readonly property int shellWingWidth: Commons.Style.space(14)
  readonly property int shellFitRadius: Commons.Style.space(6)
  readonly property int shellDockRadius: Commons.Style.space(8)

  readonly property bool borderEnabled: family === "v3" ? presentation.v3Border === true : v2Shell
    ? (presentation.v2Border === undefined
      ? presentation.border !== false : presentation.v2Border !== false)
    : (presentation.v1Border === undefined
      ? presentation.border !== false : presentation.v1Border !== false)
  readonly property bool panelBorderEnabled: family === "v3" ? shellStyle === "light" && presentation.v3PanelBorder === true : v2Shell
    ? presentation.panelBorder !== false : borderEnabled
  readonly property bool shadowEnabled: !clear && (family === "v3" ? presentation.v3Shadow !== false : presentation.shadow === true)
  readonly property bool v2ShadowEnabled: presentation.v2Shadow !== false
  readonly property string paperColor: shellStyle === 'paper' ? stateService?.config?.v3PaperColor ?? '' : ''
  readonly property bool fixedPaper: paperColor === 'light' || paperColor === 'dark'
  readonly property bool paperLift: fixedPaper || (shellStyle === 'paper' && glass)
  readonly property string surface: bar?.surface ?? bar?.barConfig?.background ?? 'opaque'
  readonly property bool clearRequested: shellStyle !== 'paper' && surface === 'none'
    && stateService?.config?.clearBar === true
  property bool clear: false
  property bool inverted: false
  readonly property color clearWarning: clear && family !== 'v3'
    ? stateService?.warningFor?.(paper, ink) ?? Commons.Color.urgent : 'transparent'
  readonly property color paper: inverted ? Commons.Color.foreground : !fixedPaper ? Commons.Color.background : paperColor === 'light' ? '#ece6d8' : '#1b1f21'
  readonly property color ink: inverted ? Commons.Color.background : !fixedPaper ? Commons.Color.foreground : paperColor === 'light' ? '#23272a' : '#e6e1d3'
  readonly property color sumi: paperLift ? mix(paper, ink, glassLabelAlpha || .76)
    : clear ? mix(paper, ink, .76) : Commons.Color.muted
  readonly property color sumiHi: mix(sumi, ink, 0.55)
  readonly property color seal: family === 'v3' ? bar.urgent : clear ? ink : stateService
    ? stateService.selectedColor : Commons.Color.bar.active
  readonly property color mutedInk: sumi
  readonly property color pill: clear ? 'transparent' : Qt.rgba(paper.r, paper.g, paper.b, 0.18)
  readonly property color barBackground: Qt.rgba(paper.r, paper.g, paper.b, 0.94)
  readonly property color panelBackground: family === 'v3' ? bar.background : Qt.rgba(paper.r, paper.g, paper.b, 0.94)
  readonly property bool glassRequested: !clear && surface === "glassy"
  readonly property bool probeGlass: glassRequested || (!clear && bar?.nextSurface === 'glassy')
  property var blurProbe: null
  property bool blurEnabled: false
  onProbeGlassChanged: refreshBlur()
  function refreshBlur() {
    if (!probeGlass) {
      blurEnabled = false
      if (blurProbe) blurProbe.destroy()
      blurProbe = null
    } else if (blurProbe) blurProbe.pending = true
    else blurProbe = Qt.createComponent("../../core/BlurProbe.qml").createObject(root, { tokens: root })
  }
  readonly property var regionType: glassRequested && blurEnabled
    ? Qt.createComponent("Quickshell", "Region") : null
  readonly property bool glass: regionType?.status === Component.Ready
  readonly property real glassLabelAlpha: glass && !v2Shell ? 0.92 : 0
  readonly property real glassBarAlpha: 0.55
  readonly property real glassPanelAlpha: 0.75
  readonly property color shellFill: clear ? 'transparent' : glass ? Qt.rgba(paper.r, paper.g, paper.b, glassBarAlpha) : barBackground
  readonly property color panelFill: glass ? Qt.rgba(paper.r, paper.g, paper.b, glassPanelAlpha) : panelBackground

  // All three cubics have y controls at the endpoints. Invert 3t²−2t³ at the row edge.
  function cubicX(fraction, a, b, end) {
    const t = 0.5 - Math.sin(Math.asin(1 - 2 * fraction) / 3), s = 1 - t
    return t * (3 * s * s * a + t * (3 * s * b + t * end))
  }

  // Reuse the window's scan lines across geometry changes and caret animation.
  function updateBlur(window, owner, rows) {
    if (!window) return
    let area = window.BackgroundEffect.blurRegion
    if (!rows?.length) {
      window.BackgroundEffect.blurRegion = null
      if (area) area.destroy()
      return
    }
    if (!area) area = regionType.createObject(owner)
    while (area.regions.length < rows.length) area.regions.push(regionType.createObject(area))
    for (let i = 0; i < area.regions.length; ++i) {
      const part = area.regions[i], r = rows[i]
      if (!r) { part.width = 0; continue }
      part.x = r.x; part.y = r.y
      part.width = Math.max(0, r.width); part.height = r.height
      part.radius = r.radius || 0
      part.intersection = r.cut ? Intersection.Subtract : Intersection.Combine
    }
    window.BackgroundEffect.blurRegion = area
  }
  readonly property color pillBorder: clear ? Commons.Util.alpha(ink, .3) : mix(paper, ink, 0.13)
  readonly property color islandBorder: mix(paper, ink, 0.16)
  readonly property color shellBorder: mix(paper, ink, 0.22)
  readonly property color pillShadow: Qt.rgba(0, 0, 0, 0.55)
  readonly property int pillBorderWidth: borderEnabled && (!clear || family === 'v1') ? 1 : 0
  readonly property color panelBorder: pillBorder
  readonly property int panelBorderWidth: panelBorderEnabled ? 1 : 0
  // Hosted panels have no Paper sheet to draw the outer rim for them.
  readonly property int hostedPanelBorderWidth: shellStyle === 'paper' ? pillBorderWidth : panelBorderWidth
  readonly property int panelRadius: v2Shell
    ? Commons.Style.space(6) : family === 'v3' ? 14 : pillRadius
  readonly property color shellShadow: Qt.rgba(0, 0, 0, 0.46)
  readonly property color separator: Qt.rgba(ink.r, ink.g, ink.b, 0.18)
  readonly property color paperTile: mix(paper, ink, .10)
  readonly property color fillActive: paperLift ? paperTile : Qt.rgba(seal.r, seal.g, seal.b, 0.18)
  readonly property color fillHover: paperLift ? mix(paper, ink, .07) : Qt.rgba(seal.r, seal.g, seal.b, 0.10)
  readonly property color fillIdle: paperLift ? mix(paper, ink, .04) : Qt.rgba(0, 0, 0, 0.12)
  readonly property color fillPrimaryHover: paperLift ? mix(seal, ink, .15) : Qt.lighter(seal, 1.15)

  function workspacePillPadding(style) {
    if (!v2Shell && style === "rings") return Commons.Style.space(2)
    if (inkSpacing) return pillPaddingX
    if (style !== "numbers") return Commons.Style.space(4)
    return v2Shell ? Math.max(1, Commons.Style.space(12) - Commons.Style.space(10)) : Commons.Style.space(1)
  }

  function widgetColorId(settings) {
    const value = settings && settings.color !== undefined
      ? String(settings.color) : "inherit"
    return value === "inherit" ? "inherit"
      : stateService && typeof stateService.paletteColor === "function"
        ? value : "inherit"
  }

  function widgetBorderColorId(settings) {
    const legacySurfaceColor = settings
      && settings.widgetBorderUsesSurfaceColor === true
    const value = settings && settings.widgetBorderColor !== undefined
      ? String(settings.widgetBorderColor)
      : legacySurfaceColor ? widgetColorId(settings) : "inherit"
    return value === "inherit" ? "inherit"
      : stateService && typeof stateService.paletteColor === "function"
        ? value : "inherit"
  }

  function widgetColorMode(settings) {
    const value = settings && settings.colorMode !== undefined
      ? String(settings.colorMode) : "fill"
    return ["none", "fill", "border", "both"].indexOf(value) >= 0
      ? value : "fill"
  }

  function widgetHasFill(settings) {
    if (!v2Shell) return widgetColorId(settings) !== "inherit"
    const mode = widgetColorMode(settings)
    return widgetColorId(settings) !== "inherit"
      && (mode === "fill" || mode === "both")
  }

  function widgetHasBorder(settings) {
    const mode = widgetColorMode(settings)
    return settings && settings.widgetBorder === true
      || mode === "border" || mode === "both"
  }

  function widgetSurfaceOpacity(settings) {
    const value = settings && settings.surfaceOpacity !== undefined
      ? Number(settings.surfaceOpacity) : 1
    return Math.max(0.35, Math.min(1, Number.isFinite(value) ? value : 1))
  }

  function widgetRadius(settings) {
    const value = settings && settings.widgetRadius !== undefined
      ? String(settings.widgetRadius) : "auto"
    if (value === "square") return 0
    if (value === "soft") return Commons.Style.space(6)
    if (value === "round") return pillHeight / 2
    return tileRadius
  }

  function widgetPadding(settings, decorated) {
    const value = settings && settings.widgetPadding !== undefined
      ? String(settings.widgetPadding) : "auto"
    if (value === "none") return 0
    if (value === "compact") return Commons.Style.space(3)
    if (value === "roomy") return Commons.Style.space(6)
    return decorated ? Commons.Style.space(3) : 0
  }

  function widgetBorderWidth(settings) {
    const value = settings && settings.widgetBorderWidth !== undefined
      ? Number(settings.widgetBorderWidth) : 1
    const bounded = Math.max(0.5, Math.min(2,
      Number.isFinite(value) ? value : 1))
    return Math.round(bounded * 2) / 2
  }

  function widgetFillColor(settings) {
    const id = widgetColorId(settings)
    return widgetHasFill(settings) && stateService
      ? stateService.paletteColor(id) : "transparent"
  }

  function widgetBorderColor(settings) {
    if (!widgetHasBorder(settings)) return "transparent"
    const id = widgetBorderColorId(settings)
    return id !== "inherit" && stateService
      ? stateService.paletteColor(id) : panelBorder
  }

  function widgetContentColor(settings, fallback) {
    const id = widgetColorId(settings)
    if (!widgetHasFill(settings)) return clear && family !== 'v3' ? ink : fallback
    const tone = settings && settings.tone !== undefined
      ? String(settings.tone) : "auto"
    if (tone === "background") return inverted ? ink : paper
    if (tone === "foreground") return inverted ? paper : ink
    return stateService
        && typeof stateService.paletteContrastColor === "function"
      ? stateService.paletteContrastColor(id) : fallback
  }

  function mix(base, toward, amount) {
    return Qt.rgba(
      base.r * (1 - amount) + toward.r * amount,
      base.g * (1 - amount) + toward.g * amount,
      base.b * (1 - amount) + toward.b * amount,
      1)
  }

  visible: false
  width: 0
  height: 0
}
