import QtQuick
import qs.Commons as Commons
import "../shibumi" as Shared
import "Paper.js" as Paper

Shared.VisualTokens {
  readonly property bool strips: shellStyle === 'paper'
  readonly property int sheetHalf: 18
  readonly property int bw: strips ? 45 : 32
  readonly property int cardInset: strips ? Math.round(bw / 2 + sheetHalf + 11) : bw + 10
  readonly property int bindingSpace: strips ? 7 : 0
  readonly property real blur: 5
  readonly property real bloom: 11
  readonly property real warningBlur: 9
  readonly property color glow: Commons.Util.alpha(ink, !dark ? 0 : mono ? 0.18 : 0.55)
  readonly property color halo: Commons.Util.alpha(accent, dark ? 1 : mono ? 0.45 : 0.8)
  readonly property color hot: mono ? ink : mix(accent, Qt.rgba(1,1,1,1), dark ? 0.74 : 0.08)
  readonly property color warningCore: dark ? mix(warning, Qt.rgba(1,1,1,1), 0.25) : warning

  function ancestor(item, key) {
    for (let p = item.parent; p; p = p.parent) if (p[key]) return p
    return null
  }
  function signFor(item) { return ancestor(item, 'lightRow') }
  function lightFor(item) { return ancestor(item, 'signTokens')?.signTokens ?? null }
  readonly property bool dark: paper.hslLightness < ink.hslLightness
  readonly property bool mono: presentation.accent === "accent" && Commons.Color.accent.hsvSaturation < 0.12
  readonly property color plate: clear || fixedPaper ? paper : strips ? Commons.Util.alpha(dark ? mix(paper, ink, .05) : paper, 1) : dark ? mix(paper, Qt.rgba(0, 0, 0, 1), 0.45) : Commons.Util.alpha(paper, 1)
  readonly property color body: mono && !paperLift ? mix(paper, ink, dark ? 0.58 : 0.5) : ink
  readonly property color signInk: steps.signInk ?? ink
  readonly property color core: paperLift ? signInk : !dark ? body : mono ? mix(paper, ink, 0.62)
    : mix(ink, Qt.rgba(1, 1, 1, 1), 0.45)
  readonly property color accent: clear && steps.lift ? steps.lift(selected, 3) : strips && steps.accent ? steps.accent : selected
  function drawThreadSample(c, width, end) { Paper.drawThread(c, width, cord, end, 7) }
  readonly property color cord: {
    const key = strips && stateService?.config?.v3Thread
    // Even the default thread follows the opaque accent, not the glass text lift.
    const color = key ? stateService.paletteColor(key) : Qt.darker(steps.paperAccent ?? accent, 1.14)
    return fixedPaper && steps.lift ? steps.lift(color, 3, plate, ink) : color
  }
  readonly property color selected: presentation.accent === "accent" ? Commons.Color.accent
    : stateService?.selectedColor ?? Commons.Color.accent
  readonly property real fade: 0.38
  // Solve once per palette, not per stroke or hover frame. Use the brightest
  // possible backdrop on dark plates and the darkest on light ones.
  readonly property var steps: {
    const channel = x => x <= 0.04045 ? x / 12.92 : Math.pow((x + 0.055) / 1.055, 2.4)
    const light = c => 0.05 + 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b)
    const backdrop = dark ? Qt.rgba(1,1,1,1) : Qt.rgba(0,0,0,1)
    let alpha = glass ? glassBarAlpha : glassRequested && !strips ? .94 : 1
    let base = mix(backdrop, plate, alpha)
    const contrast = (c, surface = base, reverse = dark) => reverse ? light(c) / light(surface) : light(surface) / light(c)
    while (!strips && alpha < 1 && contrast(ink) < 3.2) {
      alpha = Math.min(1, alpha + 0.02)
      base = mix(backdrop, plate, alpha)
    }
    // Match the approved faded rail (~1.16). Leave passing colours alone;
    // allow for 8-bit rounding when lifting the others towards theme ink.
    // Paper keeps the requested glass alpha even on a white desktop.
    // Extend the lift to pure white/black if theme ink cannot reach the floor.
    const limit = strips && glass ? (dark ? Qt.rgba(1,1,1,1) : Qt.rgba(0,0,0,1)) : ink
    const lift = (color, floor, surface = base, toward = limit, reverse = dark, solid = paperLift) => {
      for (let i = 0; i < 50; ++i) {
        const next = i ? Qt.tint(color, Commons.Util.alpha(toward, i / 50)) : color
        const painted = Qt.tint(surface, next)
        if (contrast(painted, surface, reverse) >= floor + (i || solid ? 0.04 : 0)
            && (solid || contrast(mix(surface, painted, fade), surface) >= 1.155)) return next
      }
      return toward
    }
    const card = glass ? mix(backdrop, plate, glassPanelAlpha) : paperTile
    // A raised track can be brighter than the lettering. Tint the card
    // instead, leaving room for readable ink even on the worst backing.
    const tag = color => {
      let amount = dark ? .16 : .13
      while (amount > 0 && contrast(backdrop, mix(card, ink, amount)) < 4.55)
        amount = Math.max(0, amount - .01)
      const marked = mix(card, ink, amount)
      const on = (c, floor, surface) => contrast(c, surface) >= floor ? c
        : lift(c, floor, surface, backdrop, dark, true)
      return { mark: Commons.Util.alpha(ink, amount), sign: strips ? color : on(color, 3, card),
        markedSign: on(color, 3, marked), markedInk: on(ink, 4.5, marked) }
    }
    // Preserve hues against the plate itself. Near-greys still need the
    // full glass lift to stay legible on a bright/dark desktop.
    const neutral = color => Math.max(color.r, color.g, color.b) - Math.min(color.r, color.g, color.b) < .12
    const signs = (color, dim, track) => {
      const stock = strips ? plate : paper, backed = mix(backdrop, stock, strips || clear ? alpha : shellFill.a)
      const surface = glass && !neutral(color) ? stock : backed
      const depth = ref => contrast(Qt.tint(surface, ref), surface)
      const solve = floor => lift(color, floor, surface, !glass && contrast(ink, surface) >= floor + .04 ? ink : backdrop, dark, true)
      const empty = strips ? track : dim
      const sign = solve(3.03), text = solve(4.55)
      // Aim just below Theme to allow for lift's upward steps and 8-bit rounding.
      const quiet = (ref, tone) => lift(surface, Math.min(depth(ref) * .91, depth(tone) * .75), surface, tone, dark, true)
      const hover = strips ? accent : hot
      const close = c => Math.hypot(c.r-hover.r, c.g-hover.g, c.b-hover.b) < .18
      return { sign, text, dim: quiet(dim, sign), track: quiet(track, sign), empty: quiet(empty, text), date: quiet(dim, text),
        hot: close(sign) ? ink : hover, textHot: close(sign) || close(text) ? ink : hover }
    }
    if (paperLift) {
      // Text must also pass on the most strongly tinted control. Swatches
      // show the actual palette, so lift their labels, not their fills.
      const text = color => lift(color, 4.5, contrast(card, paperTile) > 1 ? card : paperTile)
      const onPaper = color => lift(lift(color, 4.5, paperTile, ink), 3, plate, ink)
      const palette = color => glass && !neutral(color) ? onPaper(color) : text(color)
      const highlight = color => glass && neutral(color) ? lift(text(color), 3) : onPaper(color)
      const paperAccent = fixedPaper ? onPaper(selected) : lift(selected, 3, plate, ink, dark, false)
      const label = fill => {
        const white = light(fill) < Math.sqrt(.05 * 1.05)
        return lift(white === dark ? ink : paper, 4.5, fill, white ? Qt.rgba(1,1,1,1) : Qt.rgba(0,0,0,1), white)
      }
      return { alpha, signs, tag, lift, text: palette, label, highlight, paperAccent, signInk: lift(ink, 3), dim: lift(text(sumi), 3),
        track: lift(mix(plate, ink, .29), 3), accent: glass ? highlight(selected) : paperAccent }
    }
    const dim = lift(mix(sumi, ink, dark ? 0.4 : 0.35), 3)
    if (strips) return { alpha, signs, dim, track: lift(mix(plate, ink, .29), 1.6), accent: lift(selected, 3) }
    // Islands composite the rail first, then the arc.
    const frame = tone => {
      const surface = !clear && neutral(tone) ? mix(backdrop, paper, shellFill.a) : paper
      const white = Qt.rgba(1,1,1,1), end = dark ? white : Qt.rgba(0,0,0,1)
      const rail = Commons.Util.alpha(lift(tone, 3, paper, end), dark ? .34 : .30)
      // Leave headroom for Dimmed mode.
      const lit = lift(dark ? mix(tone, white, .2) : tone, 3.2, surface, end)
      const under = Qt.tint(surface, rail)
      const level = (k, target, cap) => {
        while (k < cap && contrast(mix(under, lit, k), surface) < target) k = Math.min(cap, k + .02)
        return k
      }
      return {rail, lit, strength: level(.5, 2, .75), flash: level(.9, 3.06, 1)}
    }
    return { alpha, signs, tag, track: lift(rail, 1.6), dim, frame, lift }
  }
  readonly property string signKey: stateService?.config?.v3SignColor ?? ''
  readonly property var signs: signKey ? steps.signs(stateService.paletteColor(signKey), dim, track) : null
  readonly property var tag: glass && steps.tag ? steps.tag(accent) : null
  readonly property color mark: tag?.mark ?? track
  readonly property string frameKey: strips ? '' : stateService?.config?.v3FrameColor ?? ''
  readonly property var frame: frameKey && steps.frame ? steps.frame(stateService.paletteColor(frameKey)) : null
  readonly property color plateFill: Commons.Util.alpha(plate, steps.alpha)
  readonly property color cardFill: glass ? Commons.Util.alpha(plate, glassPanelAlpha)
    : glassRequested && !strips ? Commons.Util.alpha(plate, .94) : plate
  readonly property bool castShadow: shadowEnabled && !glass
  readonly property color dim: steps.dim
  readonly property color track: steps.track
  readonly property color themeWarning: stateService?.warningFor?.(plate, ink) ?? Commons.Color.urgent
  readonly property color warning: steps.highlight ? steps.highlight(themeWarning) : themeWarning
  readonly property color warningTrack: Commons.Util.alpha(warning, dark ? 0.28 : 0.24)
  readonly property color rail: dark ? Commons.Util.alpha(mix(sumi, ink, 0.35), glass ? 0.48 : 0.26)
    : Commons.Util.alpha(ink, glass ? 0.29 : 0.15)
  readonly property color shade: dark ? Qt.rgba(0, 0, 0, 0.45)
    : Qt.rgba(ink.r * 0.6, ink.g * 0.6, ink.b * 0.6, 0.28)
}
