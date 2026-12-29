pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Commons as Commons
import qs.Ui as Ui
import "../hancore.shibumi.state/lib/presentation" as Presentation

Ui.Panel {
  id: root

  moduleName: "hancore.shibumi.ai"
  manageIpc: false
  Presentation.HostTokens { id: hostTokens; bar: root.bar }
  property url panelSource: Qt.resolvedUrl("AiUsagePanel.qml")
  property var aiServiceOverride: null
  readonly property var aiService: aiServiceOverride
    || (bar && bar.shell && typeof bar.shell.serviceFor === "function"
      ? bar.shell.serviceFor("hancore.shibumi.ai") : null)
  property var registeredPresentationService: null
  function syncPresentationService() {
    if (registeredPresentationService === aiService) return
    if (registeredPresentationService)
      registeredPresentationService.releasePresentation(root)
    registeredPresentationService = aiService
      && typeof aiService.registerPresentation === "function" ? aiService : null
    if (registeredPresentationService) registeredPresentationService.registerPresentation(root)
  }
  onAiServiceChanged: syncPresentationService()
  Component.onCompleted: syncPresentationService()
  Component.onDestruction: if (registeredPresentationService)
    registeredPresentationService.releasePresentation(root)
  readonly property var provider: aiService ? aiService.selectedProvider : null
  readonly property string providerId: provider
    ? String(provider.providerId || "") : ""
  readonly property int usagePercent: aiService
    ? aiService.usagePercent(provider) : -1
  readonly property int steppedPercent: sign || usagePercent < 0
    ? 0 : Math.round(usagePercent / 5) * 5
  readonly property var tokens: bar && "visualTokens" in bar
    && bar.visualTokens ? bar.signPalette ?? bar.visualTokens : hostTokens
  // Preserve the source ink -> seal treatment while appearance is inherited.
  // Any explicit V1 or V2 fill uses one contrast-aware tone for both layers.
  readonly property bool customFillActive: !!(tokens
    && typeof tokens.widgetHasFill === "function"
    && tokens.widgetHasFill(settings))
  readonly property color defaultUsageIconColor: bar
    ? bar.signPalette?.seal ?? bar.urgent : Commons.Color.accent
  readonly property color widgetInk: customFillActive && tokens
    && typeof tokens.widgetContentColor === "function"
    ? tokens.widgetContentColor(settings, defaultUsageIconColor)
    : defaultUsageIconColor
  readonly property color baseIconColor: customFillActive
    ? widgetInk : tokens && tokens.ink !== undefined
      ? tokens.ink : (bar ? bar.foreground : Commons.Color.foreground)
  readonly property color usageIconColor: widgetInk
  readonly property real baseIconOpacity: customFillActive ? 0.65
    : providerId === "claude" ? 0.25
      : providerId === "opencode" ? 0.5 : 0.65
  readonly property bool claudeLayersAligned:
    Math.abs(claudeGlyphBase.x
      - (claudeUsageClip.x + claudeUsageGlyph.x)) < 0.01
    && Math.abs(claudeGlyphBase.y
      - (claudeUsageClip.y + claudeUsageGlyph.y)) < 0.01
    && claudeGlyphBase.width === claudeUsageGlyph.width
    && claudeGlyphBase.height === claudeUsageGlyph.height
  readonly property bool iconOnly: tokens.v2Shell !== true
    && setting("displayMode", "full") === "icon-only"
  readonly property string displayMode: iconOnly ? "icon" : String(
    setting("displayMode", setting("compact", false) ? "icon" : "full"))
  readonly property bool compact: displayMode === "icon"
  readonly property int providerIconSlotWidth: 20
  readonly property int providerIconSlotHeight: 16
  readonly property int claudeGlyphPixelSize: 15
  readonly property int providerGlyphWidth: providerId === "opencode" ? 15
    : providerId === "claude" ? 15 : 14
  readonly property int providerGlyphHeight: providerId === "opencode" ? 10
    : providerId === "claude" ? 15 : 14
  readonly property int providerGlyphHorizontalOffset: 0
  readonly property int providerContentHorizontalOffset:
    providerId !== "claude" && providerId !== "opencode" && displayMode !== "text" ? -1 : 0
  readonly property var interactionTarget: actionButton
  readonly property bool panelLoaded: panelLoader.item !== null
  readonly property var panelItem: panelLoader.item
  readonly property string tooltipText: aiService
    ? aiService.tooltipText() : "No AI usage providers detected"

  function lightReadings(p) {
    if (!p || !aiService || p.ready === false || p.fresh === false) return {}
    const limits = aiService.limitWindows(p)
    const session = limits.find(l => l.title === 'Session'), week = limits.find(l => l.title === 'Weekly')
    if (!session && !week) return {session: aiService.usagePercent(p) / 100}
    return {session: session ? session.percent / 100 : -1, week: week ? week.percent / 100 : -1}
  }
  function lightTag() {
    const [heading, ...details] = tooltipText.split('\n')
    return [0xF06A9, heading, usagePercent >= 0 ? usagePercent + '%' : '', ...details]
  }
  readonly property var sign: tokens.signFor?.(root) ?? null
  visible: !!aiService && aiService.providers.length > 0
  implicitWidth: visible ? aiSurface.implicitWidth : 0
  implicitHeight: !visible ? 0 : sign ? sign.lightRow.height : bar ? bar.barSize : Commons.Style.space(35)

  readonly property var markCandidates: {
    if (!providerId || providerId === "claude" || providerId === "opencode") return []
    const path = aiService && "omarchyPath" in aiService ? String(aiService.omarchyPath || "") : ""
    const candidates = providerId === "codex" ? [Qt.resolvedUrl("assets/codex.svg")]
      : providerId === "agy" ? [Qt.resolvedUrl("assets/agy.svg")] : []
    const surface = bar ? bar.signPalette?.paper ?? bar.background : Commons.Color.background
    const channel = value => value <= 0.03928 ? value / 12.92 : Math.pow((value + 0.055) / 1.055, 2.4)
    const light = 0.2126 * channel(surface.r) + 0.7152 * channel(surface.g) + 0.0722 * channel(surface.b) >= 0.5
    if (path) {
      const base = "file://" + path + "/shell/plugins/agents/assets/" + providerId
      if (light) candidates.push(base + "-light.svg")
      candidates.push(base + ".svg")
    }
    return candidates
  }

  function syncPanelLoader() {
    if (!opened) {
      panelLoader.source = ""
      return
    }
    if (aiService && typeof aiService.rescanAgents === "function") aiService.rescanAgents()
    panelLoader.setSource(panelSource, {
      anchorItem: aiSurface,
      bar: root.bar,
      ownerWidget: root,
      aiService: root.aiService
    })
  }

  function childPanelWidget(pluginId) {
    const id = String(pluginId || "")
    return id === moduleName || id === "omarchy.agents"
      || id === "omarchy.model-usage" ? root : null
  }

  onOpenedChanged: syncPanelLoader()

  // The frame picker loads the same provider artwork without registering another cell.
  readonly property Component lightMark: Item {
    id: artwork
    readonly property color ink: parent.ink
    Presentation.LightText {
      text: root.providerId === 'claude' ? claudeGlyphBase.text : mark.visible ? '' : providerMark.fallbackText
      font.family: root.providerId === 'claude' ? claudeGlyphBase.font.family : 'Material Symbols Rounded'; font.weight: Font.Normal
      pixels: 16; limit: 15; centerY: artwork.height / 2; color: artwork.ink
    }
    Canvas {
      id: mark
      readonly property bool wide: root.providerId === 'opencode'
      readonly property string asset: wide ? Qt.resolvedUrl('assets/opencode-mark.svg') : providerMark.resolvedSource
      visible: !!asset
      anchors.centerIn: parent; anchors.alignWhenCentered: false
      width: 64; height: 64; scale: .25
      onAssetChanged: if (asset) { loadImage(asset); requestPaint() }
      onImageLoaded: requestPaint()
      readonly property color tint: artwork.ink
      onTintChanged: requestPaint()
      onPaint: {
        const c = getContext('2d'), agy = root.providerId === 'agy'
        // Compensate for Antigravity's padded viewBox, not its advance.
        const w = agy ? 62 : 58, h = agy ? 54 : wide ? 37 : 58
        c.reset()
        if (!asset || !isImageLoaded(asset)) return
        c.drawImage(asset, (width-w)/2, (height-h)/2, w, h)
        c.globalCompositeOperation = 'source-in'
        c.fillStyle = tint; c.fillRect(0,0,width,height)
      }
    }
  }

  Item {
    id: aiSurface
    anchors.centerIn: parent
    implicitWidth: root.sign ? root.sign.hitWidth : contentRow.implicitWidth + 2 * (root.tokens ? root.tokens.pillPaddingX : 9)
    implicitHeight: root.sign ? root.height : root.tokens ? root.tokens.slotHeight : Commons.Style.space(28)
    width: implicitWidth
    height: implicitHeight

    Loader {
      active: !!root.sign && !root.sign.m.paper && root.visible
      z: 1
      anchors.fill: parent
      sourceComponent: Presentation.LightCell {
        id: ring
        m: root.sign.m
        open: root.opened
        readonly property color ink: hovered || open ? dye?.hot ?? m.palette.hot : dye?.sign ?? m.palette.core
        Loader {
          anchors.fill: parent
          readonly property color ink: ring.ink
          sourceComponent: root.lightMark
        }
      }
    }

    Loader {
      active: !!root.sign?.m.paper && root.visible; anchors.fill: parent; z: 1
      sourceComponent: Presentation.PaperSign {
        provider: root; glyph: String.fromCodePoint(0xF06A9); optical: .93
        faint: !root.provider || root.provider.ready === false || root.provider.fresh === false || root.usagePercent < 0
      }
    }
    Presentation.PillSurface {
      visible: !root.sign
      tokenSource: root.tokens
      settings: root.settings
      v1AppearanceEnabled: true
      anchors.fill: parent
      anchors.topMargin: root.tokens
        ? Math.round((parent.height - root.tokens.pillHeight) / 2) : 0
      anchors.bottomMargin: root.tokens
        ? Math.round((parent.height - root.tokens.pillHeight) / 2) : 0
      bar: root.bar
    }

    Ui.WidgetButton {
      id: actionButton
      anchors.fill: parent
      bar: root.bar
      text: " "
      keepSpace: true
      horizontalMargin: 0
      verticalPadding: 0
      fixedWidth: aiSurface.width
      fixedHeight: aiSurface.height
      tooltipText: root.tooltipText
      onPressed: function(button) {
        if (!root.aiService) return
        if (button === Qt.RightButton) root.aiService.refreshAll(true)
        else if (button === Qt.MiddleButton) root.aiService.cycleTool(1)
        else root.toggle()
      }
      onWheelMoved: function(delta) {
        if (root.aiService) root.aiService.cycleTool(delta > 0 ? -1 : 1)
      }
    }

    Presentation.InkRow {
      id: contentRow
      visible: !root.sign
      inkGap: root.tokens && root.tokens.inkSpacing ? root.tokens.contentGap : -1
      boundLastAdvance: root.tokens.v2Shell === true
      optical: !root.bar || !root.bar.vertical
      anchors.centerIn: parent
      anchors.horizontalCenterOffset: root.providerContentHorizontalOffset
      spacing: root.tokens ? root.tokens.compactGap : Commons.Style.space(5)

      Item {
        id: providerIcon
        visible: root.displayMode !== "text"
        anchors.verticalCenter: parent.verticalCenter
        width: root.providerIconSlotWidth
        height: root.providerIconSlotHeight
        readonly property real inkLeft: providerGlyph.x + (root.providerId === "claude"
          ? claudeGlyphBase.x + claudeGlyphBase.inkLeft : 0)
        readonly property real inkRight: providerGlyph.x + (root.providerId === "claude"
          ? claudeGlyphBase.x + claudeGlyphBase.inkRight : providerGlyph.width)

        Item {
          id: providerGlyph
          anchors.centerIn: parent
          anchors.horizontalCenterOffset: root.providerGlyphHorizontalOffset
          width: root.providerGlyphWidth
          height: root.providerGlyphHeight

          Item {
            id: claudeIcon
            anchors.fill: parent
            visible: root.providerId === "claude"

            Presentation.BarGlyph {
              id: claudeGlyphBase
              // Keep the original advance/line box for both aligned layers.
              optical: !root.bar || !root.bar.vertical
              anchors.centerIn: parent
              text: "\udb85\ude7a"
              color: Qt.rgba(root.baseIconColor.r,
                root.baseIconColor.g, root.baseIconColor.b,
                root.baseIconOpacity)
              font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
              font.pixelSize: root.claudeGlyphPixelSize
              renderType: Text.QtRendering
            }

            Item {
              id: claudeUsageClip
              width: parent.width
              height: root.steppedPercent > 0
                ? Math.min(parent.height, Math.max(parent.height * root.steppedPercent / 100,
                    parent.height * 0.25)) : 0
              anchors.bottom: parent.bottom
              clip: true
              Behavior on height { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }

              Presentation.BarGlyph {
                id: claudeUsageGlyph
                optical: !root.bar || !root.bar.vertical
                x: claudeGlyphBase.x
                y: claudeGlyphBase.y - claudeUsageClip.y
                width: claudeGlyphBase.width
                height: claudeGlyphBase.height
                text: "\udb85\ude7a"
                color: root.usageIconColor
                font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
                font.pixelSize: root.claudeGlyphPixelSize
                renderType: Text.QtRendering
              }
            }
          }

          OpenCodeUsageIcon {
            anchors.fill: parent
            visible: root.providerId === "opencode"
            baseColor: root.baseIconColor
            fillColor: root.usageIconColor
            baseOpacity: root.baseIconOpacity
            usageFraction: root.steppedPercent > 0
              ? Math.min(1, Math.max(root.steppedPercent / 100, 0.22)) : 0
          }

          Item {
            id: providerImage
            anchors.fill: parent
            visible: root.providerId !== "claude" && root.providerId !== "opencode"
            Presentation.BarInk { id: imageInk; target: providerImage }
            transform: Translate {
              x: imageInk.enabled ? imageInk.snapX(0) : 0
              y: imageInk.enabled ? imageInk.rectangleY(providerImage.height) : 0
            }

            TintedImage {
              id: providerMark
              anchors.fill: parent
              candidates: root.markCandidates
              fallbackText: "smart_toy"
              sourceSize: root.providerId === "opencode"
                ? Qt.size(20, 12) : Qt.size(56, 56)
              smooth: root.providerId !== "opencode"
              mipmap: root.providerId !== "opencode"
              tint: Qt.rgba(root.baseIconColor.r,
                root.baseIconColor.g, root.baseIconColor.b,
                root.baseIconOpacity)
            }

            Item {
              width: parent.width
              height: root.steppedPercent > 0
                ? Math.min(parent.height, Math.max(parent.height * root.steppedPercent / 100,
                    parent.height * 0.22)) : 0
              anchors.bottom: parent.bottom
              clip: true
              Behavior on height { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }

              TintedImage {
                width: providerGlyph.width
                height: providerGlyph.height
                anchors.bottom: parent.bottom
                candidates: root.markCandidates
                fallbackText: "smart_toy"
                sourceSize: root.providerId === "opencode"
                  ? Qt.size(20, 12) : Qt.size(56, 56)
                smooth: root.providerId !== "opencode"
                mipmap: root.providerId !== "opencode"
                tint: root.usageIconColor
              }
            }
          }
        }
      }

      Presentation.IconText {
        barText: true
        visible: root.displayMode !== "icon"
        anchors.verticalCenter: parent.verticalCenter
        text: !root.sign && root.usagePercent >= 0
          ? String(root.usagePercent).padStart(2, "0") + "%" : "—"
        color: root.widgetInk
        font.family: root.bar ? root.bar.fontFamily : Commons.Style.font.family
        font.pixelSize: root.tokens.labelSize
        renderType: Text.NativeRendering
      }
    }
  }

  // The original pixel mark, rasterized at its native grid before nearest sampling.
  component OpenCodeUsageIcon: Item {
    id: iconRoot
    required property color baseColor
    required property color fillColor
    required property real baseOpacity
    required property real usageFraction

    Presentation.BarInk { id: placement; target: iconRoot }
    Item {
      id: paint
      width: Math.round(iconRoot.width * placement.dpr) / placement.dpr
      height: Math.round(width * placement.dpr * 14 / 22) / placement.dpr
      x: placement.snapX((iconRoot.width - width) / 2)
      y: placement.rectangleY(height)

      Image {
        id: mark
        anchors.fill: parent
        visible: false
        source: Qt.resolvedUrl("assets/opencode-mark.svg")
        // Qt scales SVG requests by DPR before rasterizing them.
        sourceSize: Qt.size(Math.max(1, Math.round(22 / placement.dpr)),
          Math.max(1, Math.round(14 / placement.dpr)))
        fillMode: Image.Stretch
        smooth: false
        mipmap: false
      }
      MultiEffect {
        anchors.fill: parent
        source: mark
        colorization: 1
        colorizationColor: Qt.rgba(iconRoot.baseColor.r, iconRoot.baseColor.g, iconRoot.baseColor.b, 1)
        opacity: iconRoot.baseColor.a * iconRoot.baseOpacity
      }
      Item {
        anchors.bottom: parent.bottom
        width: parent.width
        height: Math.round(parent.height * iconRoot.usageFraction * placement.dpr) / placement.dpr
        clip: true
        Behavior on height { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
        MultiEffect {
          anchors.bottom: parent.bottom
          width: paint.width
          height: paint.height
          source: mark
          colorization: 1
          colorizationColor: Qt.rgba(iconRoot.fillColor.r, iconRoot.fillColor.g, iconRoot.fillColor.b, 1)
          opacity: iconRoot.fillColor.a
        }
      }
    }
  }

  Loader {
    id: panelLoader
  }
}
