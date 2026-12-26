pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons as Commons
import qs.Ui as Ui
import "Model.js" as Model
import "../hancore.shibumi.state/lib/presentation" as Presentation

ShibumiPanel {
  id: panel

  required property var ownerWidget
  required property var updateService
  property var stateService: null

  property string activeTab: "packages"
  property Component packagesComponent: Component {
    PackagesTab { updateService: panel.updateService; panel: panel }
  }
  property Component themesComponent: Component {
    ThemesTab { updateService: panel.updateService; panel: panel }
  }

  // A refresh error can leave an earlier, counted snapshot in place.
  readonly property var packageCount: {
    const state = updateService.packageState.state
    return state === "current" || state === "updates" ? updateService.packageCount : null
  }
  readonly property bool allThemesOffline: updateService.themeState.total > 0 && updateService.themeState.reachable === 0
  readonly property var themeCount: {
    const state = updateService.themeState
    return state.checkedEpoch > 0 && !allThemesOffline && (!state.degraded || state.themes.length > 0)
      ? updateService.themeCount : null
  }

  function checkLabel() {
    if (activeTab === "packages") {
      const state = updateService.packageState
      if (packageCount === null && (state.state !== "loading" || updateService.packageError))
        return "package check unavailable"
      return Model.checkedLabel(state.checkedEpoch).toLowerCase()
    }
    const state = updateService.themeState
    if (state.degraded || allThemesOffline || (themeCount === null && updateService.themeError))
      return "theme check incomplete"
    return Model.checkedLabel(state.checkedEpoch).toLowerCase()
  }

  readonly property var widgetPreferences: {
    const config = stateService && stateService.config
      ? stateService.config : ({})
    const widgets = config.widgets || ({})
    const group = widgets.G3 || ({})
    return group[ownerWidget.moduleName] || ({})
  }
  readonly property bool packageBadgeEnabled:
    widgetPreferences.packageBadge !== false
  readonly property bool themeBadgeEnabled:
    widgetPreferences.themeBadge !== false
  readonly property string fontFamily: bar
    ? String(bar.fontFamily || Commons.Style.font.family)
    : Commons.Style.font.family

  owner: ownerWidget
  open: ownerWidget.opened
  focusTarget: keyCatcher
  contentWidth: fittedContentWidth(Commons.Style.space(520))
  contentHeight: fittedContentHeight(body.fixedHeight + tab.implicitHeight, Commons.Style.space(460))

  function setBadgePreference(key, value) {
    return stateService && typeof stateService.setWidgetSetting === "function"
      ? stateService.setWidgetSetting(
          "G3", ownerWidget.moduleName, key, value) : false
  }

  Component.onCompleted: activeTab = updateService.preferredTab()

  Ui.PanelKeyCatcher {
    id: keyCatcher
    anchors.fill: parent
    onCloseRequested: panel.ownerWidget.close()
    onTabRequested: function(direction) { panel.ownerWidget.switchPanel(direction) }
    onTextKey: function(text) {
      if (text.toLowerCase() === "r" && !panel.updateService.busy) panel.updateService.refreshAll()
    }
    onMoveRequested: function(dx, _dy) {
      if (dx < 0) panel.activeTab = "packages"
      else if (dx > 0) panel.activeTab = "themes"
    }

    Column {
      id: body
      anchors.fill: parent
      spacing: Commons.Style.space(8)
      readonly property real fixedHeight: head.height + tabs.height + footer.height + 1 + spacing * 4

      Presentation.PanelHead {
        id: head
        panel: panel
        icon: "\udb81\udeb0"; iconFamily: panel.fontFamily
        title: "Updates"
        status: {
          const p = panel.packageCount ?? "—", t = panel.themeCount ?? "—"
          return p + (p === 1 ? " package" : " packages") + " · " + t + (t === 1 ? " theme" : " themes")
            + " · " + panel.checkLabel()
        }
        value: {
          const partial = panel.packageCount === null || panel.themeCount === null
          const count = partial ? (panel.packageCount ?? panel.themeCount) : panel.ownerWidget.updateCount
          if (partial && !count) return "—"
          return count > 99 ? "99+" : String(count)
        }
      }

      Row {
        id: tabs
        width: parent.width
        spacing: Commons.Style.space(6)
        Repeater {
          model: ["packages", "themes"]
          delegate: PanelButton {
            required property string modelData
            width: (tabs.width - tabs.spacing) / 2
            panel: panel
            text: (modelData === "packages" ? "Packages (" + (panel.packageCount ?? "—")
              : "Themes (" + (panel.themeCount ?? "—")) + ")"
            selected: panel.activeTab === modelData
            onClicked: panel.activeTab = modelData
          }
        }
      }
      Loader {
        id: tab
        width: parent.width
        height: Math.max(1, parent.height - body.fixedHeight)
        sourceComponent: panel.activeTab === "packages" ? panel.packagesComponent : panel.themesComponent
      }
      Rectangle { width: parent.width; height: 1; color: panel.dividerColor }
      Row {
        id: footer
        width: parent.width
        spacing: Commons.Style.space(8)
        Caption {
          text: "COUNT IN BAR"
          color: panel.controlMutedHigh
          font.letterSpacing: 1
          width: parent.width - packages.width - themes.width - packageSwitch.width - themeSwitch.width - 4 * parent.spacing
        }
        Caption { id: packages; text: "Packages" }
        Presentation.PanelSwitch {
          id: packageSwitch
          panel: panel; label: "Count packages in bar"
          checked: panel.packageBadgeEnabled; enabled: !!panel.stateService
          onToggled: panel.setBadgePreference("packageBadge", !checked)
        }
        Caption { id: themes; text: "Themes" }
        Presentation.PanelSwitch {
          id: themeSwitch
          panel: panel; label: "Count themes in bar"
          checked: panel.themeBadgeEnabled; enabled: !!panel.stateService
          onToggled: panel.setBadgePreference("themeBadge", !checked)
        }
      }
    }
  }

  component Caption: Text {
    anchors.verticalCenter: parent.verticalCenter
    color: panel.controlForeground
    font.family: panel.fontFamily; font.pixelSize: Commons.Style.font.caption
  }
}
