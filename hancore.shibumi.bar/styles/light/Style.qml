pragma ComponentBehavior: Bound

import QtQuick
import "." as Light

Item {
  id: root

  property var bar: null
  readonly property int contractVersion: 1
  readonly property string styleId: bar?.styleId ?? "light"
  readonly property string displayName: styleId === "paper" ? "Paper" : "Light"
  readonly property int sizeHorizontal: tokens.barHeight
  readonly property int exclusiveSizeHorizontal: tokens.exclusiveHeight
  readonly property bool vertical: true
  readonly property int sizeVertical: tokens.bw
  readonly property int tooltipGap: 10
  readonly property int colorTransitionDuration: tokens.colorDuration
  readonly property string fontFamily: tokens.fontFamily
  readonly property color foreground: tokens.ink
  readonly property color barForeground: tokens.ink
  readonly property color background: tokens.plate
  readonly property color urgent: tokens.accent
  readonly property var visualTokens: tokens
  readonly property Component barSurfaceComponent: Component {
    Light.BarSurface { bar: root.bar; paletteTokens: root.bar?.signPalette ?? tokens }
  }
  readonly property Component tooltipSurfaceComponent: Component {
    Light.TooltipSurface { bar: root.bar; tokens: root.visualTokens }
  }

  visible: false
  Light.VisualTokens { id: tokens; bar: root.bar }
}
