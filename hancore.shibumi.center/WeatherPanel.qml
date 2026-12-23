pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell.Io
import qs.Commons as Commons
import qs.Ui as Ui
import "WeatherLocationModel.js" as WeatherLocationModel
import "../hancore.shibumi.state/lib/presentation" as Presentation

ShibumiPanel {
  id: panel

  required property var ownerWidget
  required property var weatherService

  readonly property bool useImperial: ownerWidget.useImperial === true
  readonly property var forecastDays: weatherService
    && weatherService.forecastDays ? weatherService.forecastDays : []
  readonly property color primaryTextColor: shibumiTokens
    && shibumiTokens.paper !== undefined
    ? shibumiTokens.paper : renderedSurfaceColor
  readonly property string configuredLocationName: {
    const location = weatherService && weatherService.configuredLocation
      ? weatherService.configuredLocation : null
    return location ? String(location.name || "").trim() : ""
  }
  readonly property string displayLocation: configuredLocationName
    || (weatherService ? String(weatherService.place || "") : "")
  property bool editingLocation: false
  property bool savingLocation: false
  property bool locationInputReady: false
  property var locationSuggestions: []
  property int suggestionIndex: 0
  property string locationError: ""
  property string geocodePendingQuery: ""
  property string geocodeActiveQuery: ""
  property string geocodeOutput: ""
  readonly property string geocodeLanguage: "de"
  property alias locationEditorText: locationField.text
  readonly property bool locationCanCommit: editingLocation
    && locationInputReady && !savingLocation && !geocodeProc.running
    && locationSuggestions.length > 0
    && geocodeActiveQuery === locationField.text.trim()

  owner: ownerWidget
  open: ownerWidget.panelOpen && weatherService !== null
  focusTarget: keyCatcher
  centerOnBar: !connectedSurfaceEnabled
  centerOnBarOffset: 1
  padding: 12
  contentWidth: fittedContentWidth(300)
  contentHeight: fittedContentHeight(contentColumn.implicitHeight,
    520)

  function closePanel() {
    if (savingLocation) return
    if (editingLocation) cancelEditingLocation()
    ownerWidget.close()
  }

  function refresh() {
    if (weatherService && typeof weatherService.refresh === "function")
      weatherService.refresh(true)
  }

  function dayLabel(dateString, index) {
    const date = new Date(String(dateString || "") + "T00:00:00")
    if (isNaN(date.getTime())) return ["Today", "Tomorrow"][index] || "—"
    return ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"][date.getDay()]
  }

  function dayRange(day) {
    if (!day) return ""
    const minimum = useImperial ? day.minF : day.minC
    const maximum = useImperial ? day.maxF : day.maxC
    return minimum + "° / " + maximum + "°"
  }

  function feelsText() {
    if (!weatherService) return ""
    const value = useImperial ? weatherService.feelsF : weatherService.feelsC
    return value === "" ? "" : value + "°" + (useImperial ? "F" : "C")
  }

  function windText() {
    if (!weatherService) return ""
    const value = useImperial ? weatherService.windMph : weatherService.windKmh
    return value === "" ? "" : value + (useImperial ? " mph" : " km/h")
  }

  function startEditingLocation() {
    if (savingLocation) return
    locationInputReady = false
    locationError = ""
    locationSuggestions = []
    suggestionIndex = 0
    locationField.text = configuredLocationName
    editingLocation = true
    Qt.callLater(function() {
      if (!panel.editingLocation) return
      locationField.selectAll()
      locationField.forceActiveFocus()
      Qt.callLater(function() {
        if (panel.editingLocation) panel.locationInputReady = true
      })
    })
  }

  function cancelEditingLocation() {
    if (savingLocation) return
    locationInputReady = false
    editingLocation = false
    locationSuggestions = []
    locationError = ""
    geocodePendingQuery = ""
    geocodeDebounce.stop()
    Qt.callLater(function() {
      if (keyCatcher) keyCatcher.forceActiveFocus()
    })
  }

  function commitLocation() {
    if (savingLocation) return false
    const query = locationField.text.trim()
    if (query.length < 2) {
      locationError = "Enter at least 2 characters"
      return false
    }
    if (!WeatherLocationModel.isMeaningfulQuery(query)) {
      locationError = "No matching location"
      locationSuggestions = []
      return false
    }
    if (geocodeProc.running || geocodePendingQuery !== query
        || geocodeActiveQuery !== query) {
      locationError = "Searching…"
      requestGeocode()
      return false
    }
    if (locationSuggestions.length === 0) {
      locationError = "No matching location"
      return false
    }
    const location = WeatherLocationModel.locationCommit(locationField.text,
      locationSuggestions, suggestionIndex)
    if (!location) {
      locationError = "No matching location"
      return false
    }
    persistLocation(location.name, location.latitude, location.longitude, location.countryCode)
    return true
  }

  function pickSuggestion(suggestion) {
    if (!suggestion || savingLocation) return
    persistLocation(suggestion.name, suggestion.latitude,
      suggestion.longitude, suggestion.countryCode)
  }

  function clearLocation() {
    if (savingLocation) return
    persistLocation("", null, null)
  }

  function persistLocation(name, latitude, longitude, countryCode) {
    if (locationSaveProc.running) return
    savingLocation = true
    locationError = ""
    if (name && latitude !== null && longitude !== null) {
      locationSaveProc.command = ["omarchy-weather-location", "--set",
        String(name), latitude + "," + longitude]
      // 4.5 ignores arguments after coordinates; 4.6 saves the country.
      if (/^[A-Z]{2}$/.test(countryCode || ""))
        locationSaveProc.command = locationSaveProc.command.concat(["--country", countryCode])
    } else if (name) {
      locationSaveProc.command = ["omarchy-weather-location", "--set",
        String(name)]
    } else {
      locationSaveProc.command = ["omarchy-weather-location", "--clear"]
    }
    locationSaveProc.running = true
  }

  function requestGeocode() {
    const query = locationField.text.trim()
    if (query.length < 2) {
      geocodePendingQuery = ""
      locationSuggestions = []
      return
    }
    if (!WeatherLocationModel.isMeaningfulQuery(query)) {
      geocodePendingQuery = ""
      locationSuggestions = []
      locationError = "No matching location"
      return
    }
    geocodePendingQuery = query
    if (!geocodeProc.running) startGeocode()
  }

  function startGeocode() {
    if (!editingLocation || savingLocation || geocodeProc.running
        || geocodePendingQuery.length < 2) return
    geocodeActiveQuery = geocodePendingQuery
    geocodeOutput = ""
    locationError = ""
    geocodeProc.command = ["curl", "-fsS", "--max-time", "5",
      "--max-filesize", "65536",
      "https://geocoding-api.open-meteo.com/v1/search?name="
        + encodeURIComponent(geocodeActiveQuery)
        + "&count=5&language=" + panel.geocodeLanguage + "&format=json"]
    geocodeProc.running = true
  }

  function locationEditorContainsPoint(x, y) {
    const local = locationEditor.mapFromItem(keyCatcher, x, y)
    return local.x >= 0 && local.x <= locationEditor.width
      && local.y >= 0 && local.y <= locationEditor.height
  }

  function dismissLocationEditorAt(x, y) {
    if (!editingLocation || savingLocation
        || locationEditorContainsPoint(x, y)) return false
    cancelEditingLocation()
    return true
  }

  onOpenChanged: {
    if (open && weatherService && !weatherService.loaded) refresh()
    if (!open && editingLocation && !savingLocation) cancelEditingLocation()
  }

  property Process geocodeProcess: Process {
    id: geocodeProc
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: panel.geocodeOutput = String(text || "")
    }
    onExited: function(exitCode) {
      const currentQuery = locationField.text.trim()
      if (exitCode === 0 && panel.editingLocation
          && currentQuery === panel.geocodeActiveQuery) {
        panel.locationSuggestions =
          WeatherLocationModel.parseGeocodingResults(panel.geocodeOutput,
            panel.geocodeActiveQuery)
        panel.suggestionIndex = 0
        if (panel.locationSuggestions.length === 0)
          panel.locationError = "No matching location"
      } else if (exitCode !== 0 && panel.editingLocation
          && currentQuery === panel.geocodeActiveQuery) {
        panel.locationSuggestions = []
        panel.locationError = "Location search unavailable"
      }
      if (panel.editingLocation && !panel.savingLocation
          && panel.geocodePendingQuery !== panel.geocodeActiveQuery)
        Qt.callLater(function() { panel.startGeocode() })
    }
  }

  property Timer geocodeDebounceTimer: Timer {
    id: geocodeDebounce
    interval: 300
    onTriggered: panel.requestGeocode()
  }

  property Process locationSaveProcess: Process {
    id: locationSaveProc
    onExited: function(exitCode) {
      if (!panel.savingLocation) return
      panel.savingLocation = false
      if (exitCode !== 0) {
        panel.locationError = "Could not save location"
        return
      }
      if (panel.weatherService
          && typeof panel.weatherService.reloadLocation === "function")
        panel.weatherService.reloadLocation()
      panel.refresh()
      panel.cancelEditingLocation()
    }
  }

  Ui.PanelKeyCatcher {
    id: keyCatcher
    anchors.fill: parent
    blocked: panel.editingLocation
    Keys.onEscapePressed: panel.editingLocation ? panel.cancelEditingLocation() : panel.closePanel()
    onReturnRequested: panel.startEditingLocation()
    onCloseRequested: panel.closePanel()
    onTabRequested: function(direction) {
      if (panel.ownerWidget
          && typeof panel.ownerWidget.switchPanel === "function")
        panel.ownerWidget.switchPanel(direction)
    }

    TapHandler {
      enabled: panel.editingLocation && !panel.savingLocation
      acceptedButtons: Qt.LeftButton
      gesturePolicy: TapHandler.ReleaseWithinBounds
      onTapped: function(eventPoint, _button) {
        panel.dismissLocationEditorAt(
          eventPoint.position.x, eventPoint.position.y)
      }
    }

    Column {
      id: contentColumn
      width: parent.width
      spacing: 8

      Presentation.PanelHead {
        id: head
        panel: panel
        icon: panel.weatherService?.loaded && panel.weatherService.icon
          ? panel.weatherService.icon : "\ue33d"
        iconFamily: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
        title: panel.displayLocation || "Automatic"
        status: panel.weatherService?.description || "—"

        Presentation.PanelAction {
          panel: panel
          icon: "location_on"
          label: "Change weather location"
          current: panel.editingLocation
          enabled: !panel.savingLocation
          onClicked: panel.startEditingLocation()
        }
        Presentation.PanelAction {
          panel: panel
          enabled: !panel.weatherService?.refreshing
          icon: enabled ? "refresh" : "sync"
          label: enabled ? "Refresh" : "Refreshing…"
          onClicked: panel.refresh()
        }
        Presentation.PanelAction {
          panel: panel
          width: height
          label: panel.ownerWidget.unitSuffix
          onClicked: panel.ownerWidget.toggleUnit()
        }
      }

      Rectangle {
        width: parent.width
        height: 1
        color: panel.dividerColor
      }

      Item {
        width: parent.width
        height: 36

        Text {
          id: temperature
          anchors.left: parent.left
          anchors.leftMargin: -firstDigit.tightBoundingRect.x
          anchors.right: readings.left
          anchors.rightMargin: head.gutter
          anchors.verticalCenter: parent.verticalCenter
          text: panel.weatherService?.loaded
            ? panel.ownerWidget.temperature + panel.ownerWidget.unitSuffix : "—"
          textFormat: Text.PlainText
          color: panel.controlAccent
          font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
          font.pixelSize: 26
          minimumPixelSize: Commons.Style.font.body
          fontSizeMode: Text.HorizontalFit
          font.weight: Font.Medium
          renderType: Text.NativeRendering
          TextMetrics {
            id: firstDigit
            font: temperature.font
            text: temperature.text.charAt(0)
            renderType: Text.NativeRendering
          }
        }
        Row {
          id: readings
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          spacing: Commons.Style.space(14)
          Reading { caption: "FEELS"; value: panel.feelsText() }
          Reading {
            caption: "HUMID."
            value: panel.weatherService && panel.weatherService.humidity !== ""
              ? panel.weatherService.humidity + "%" : ""
          }
          Reading { caption: "WIND"; captionInset: head.bearing; value: panel.windText() }
        }
      }

      Column {
        id: locationEditor
        width: parent.width
        height: visible ? implicitHeight : 0
        visible: panel.editingLocation
        spacing: 4

        Row {
          width: parent.width
          height: 28
          spacing: 4

          TextField {
            id: locationField
            maximumLength: WeatherLocationModel.maximumQueryLength()
            width: parent.width - saveLocationAction.width
              - autoLocationAction.width - parent.spacing * 2
            height: parent.height
            enabled: !panel.savingLocation
            placeholderText: "Search city"
            color: panel.controlForeground
            placeholderTextColor: panel.controlMuted
            selectionColor: panel.controlAccent
            selectedTextColor: panel.primaryTextColor
            selectByMouse: true
            leftPadding: 4
            rightPadding: 4
            topPadding: 3
            bottomPadding: 3
            font.family: panel.bar ? panel.bar.fontFamily
              : Commons.Style.font.family
            font.pixelSize: 11

            background: Rectangle {
              radius: panel.controlRadius
              color: locationField.activeFocus
                ? panel.controlHoverFillColor : panel.controlFillColor
              border.width: panel.controlBorderWidth
              border.color: locationField.activeFocus
                ? panel.controlHoverBorderColor : panel.controlBorderColor

              Behavior on color { ColorAnimation { duration: 100 } }
              Behavior on border.color { ColorAnimation { duration: 100 } }
            }

            onTextChanged: {
              if (!panel.editingLocation || panel.savingLocation) return
              panel.locationSuggestions = []
              panel.suggestionIndex = 0
              panel.locationError = ""
              geocodeDebounce.restart()
            }

            Keys.onPressed: function(event) {
              if (event.key === Qt.Key_Escape) {
                panel.cancelEditingLocation()
                event.accepted = true
              } else if (event.key === Qt.Key_Down) {
                if (panel.suggestionIndex
                    < panel.locationSuggestions.length - 1)
                  panel.suggestionIndex++
                event.accepted = true
              } else if (event.key === Qt.Key_Up) {
                if (panel.suggestionIndex > 0) panel.suggestionIndex--
                event.accepted = true
              } else if (event.key === Qt.Key_Return
                  || event.key === Qt.Key_Enter) {
                if (panel.locationInputReady) panel.commitLocation()
                event.accepted = true
              }
            }
          }

          Presentation.PanelAction {
            id: saveLocationAction
            panel: panel
            Keys.onEscapePressed: panel.cancelEditingLocation()
            width: 28
            height: parent.height
            icon: "check"
            label: "Save weather location"
            enabled: panel.locationCanCommit
            onClicked: panel.commitLocation()
          }

          Presentation.PanelAction {
            id: autoLocationAction
            panel: panel
            Keys.onEscapePressed: panel.cancelEditingLocation()
            width: 48
            height: parent.height
            label: "AUTO"
            Accessible.name: "Use automatic weather location"
            enabled: !panel.savingLocation
            onClicked: panel.clearLocation()
          }
        }

        Column {
          width: parent.width
          height: visible ? implicitHeight : 0
          visible: !panel.savingLocation
            && panel.locationSuggestions.length > 0
          spacing: 0

          Repeater {
            model: panel.locationSuggestions

            delegate: Rectangle {
              id: suggestion
              required property var modelData
              required property int index

              width: parent.width
              height: 28
              radius: panel.controlRadius
              color: index === panel.suggestionIndex
                ? panel.controlHoverFillColor : "transparent"
              border.width: index === panel.suggestionIndex
                ? panel.controlBorderWidth : 0
              border.color: panel.controlHoverBorderColor

              Text {
                id: suggestionName
                width: 104
                anchors.left: parent.left
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.PlainText
                text: String(suggestion.modelData.name || "")
                color: suggestion.index === panel.suggestionIndex
                  ? panel.controlAccent : panel.controlForeground
                font.family: panel.bar ? panel.bar.fontFamily
                  : Commons.Style.font.family
                font.pixelSize: 11
                elide: Text.ElideRight
                renderType: Text.NativeRendering
              }

              Text {
                anchors.left: suggestionName.right
                anchors.leftMargin: 8
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.PlainText
                text: String(suggestion.modelData.description || "")
                color: panel.controlMutedHigh
                font.family: panel.bar ? panel.bar.fontFamily
                  : Commons.Style.font.family
                font.pixelSize: 10
                elide: Text.ElideRight
                renderType: Text.NativeRendering
              }

              MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: panel.suggestionIndex = suggestion.index
                onClicked: panel.pickSuggestion(suggestion.modelData)
              }
            }
          }
        }

        Text {
          width: parent.width
          visible: panel.savingLocation || geocodeProc.running
            || panel.locationError !== ""
          text: panel.savingLocation ? "Saving location…"
            : geocodeProc.running ? "Searching…" : panel.locationError
          color: panel.locationError !== ""
            ? panel.controlAccent : panel.controlMutedHigh
          font.family: panel.bar ? panel.bar.fontFamily
            : Commons.Style.font.family
          font.pixelSize: 10
          elide: Text.ElideRight
          renderType: Text.NativeRendering
        }
      }

      Rectangle {
        width: parent.width
        height: 1
        visible: forecastColumn.visible
        color: panel.dividerColor
      }

      Column {
        id: forecastColumn
        width: parent.width
        spacing: 5
        visible: panel.forecastDays.length > 0

        Text {
          text: "3-DAY FORECAST"
          color: panel.controlMutedHigh
          font.family: panel.bar ? panel.bar.fontFamily
            : Commons.Style.font.family
          font.pixelSize: 10
          font.letterSpacing: 1
          renderType: Text.NativeRendering
        }

        Repeater {
          model: panel.forecastDays

          delegate: Item {
            id: forecastRow
            required property var modelData
            required property int index

            width: forecastColumn.width
            height: 24

            Text {
              width: 42
              anchors.left: parent.left
              anchors.verticalCenter: parent.verticalCenter
              textFormat: Text.PlainText
              text: panel.dayLabel(forecastRow.modelData.date,
                forecastRow.index)
              color: panel.controlForeground
              font.family: panel.bar ? panel.bar.fontFamily
                : Commons.Style.font.family
              font.pixelSize: 11
              elide: Text.ElideRight
              renderType: Text.NativeRendering
            }

            Presentation.PanelGlyph {
              width: head.slot; height: parent.height
              inkAlignment: 0
              anchors.left: parent.left
              anchors.leftMargin: 44
              anchors.verticalCenter: parent.verticalCenter
              text: panel.weatherService.glyphForCode(
                forecastRow.modelData.code, false)
              color: panel.controlAccent
              font.family: panel.bar ? panel.bar.fontFamily
                : Commons.Style.font.family
              font.pixelSize: 14
            }

            Text {
              anchors.left: parent.left
              anchors.leftMargin: 72
              anchors.right: parent.right
              anchors.rightMargin: 48
              horizontalAlignment: Text.AlignRight
              anchors.verticalCenter: parent.verticalCenter
              textFormat: Text.PlainText
              text: panel.dayRange(forecastRow.modelData)
              color: panel.controlForeground
              font.family: panel.bar ? panel.bar.fontFamily
                : Commons.Style.font.family
              font.pixelSize: 11
              elide: Text.ElideRight
              renderType: Text.NativeRendering
            }

            Text {
              width: 38
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              text: Math.round(Number(forecastRow.modelData.rain || 0))
                + "%"
              color: panel.controlMutedHigh
              font.family: panel.bar ? panel.bar.fontFamily
                : Commons.Style.font.family
              font.pixelSize: 10
              horizontalAlignment: Text.AlignRight
              renderType: Text.NativeRendering
            }
          }
        }
      }
    }
  }

  component Reading: Column {
    required property string caption
    required property string value
    property real captionInset: 0
    visible: value !== ""
    Text {
      height: Commons.Style.space(14)
      leftPadding: parent.captionInset
      text: parent.caption
      color: panel.controlMutedHigh
      font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
      font.pixelSize: Commons.Style.font.caption
      renderType: Text.NativeRendering
    }
    Text {
      height: Commons.Style.space(16)
      text: parent.value
      textFormat: Text.PlainText
      color: panel.controlForeground
      font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
      font.pixelSize: Commons.Style.font.bodySmall
      renderType: Text.NativeRendering
    }
  }
}
