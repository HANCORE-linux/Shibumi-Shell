pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons as Commons
import qs.Ui as Ui
import "../hancore.shibumi.state/lib/presentation" as Presentation

// Layout derived from MIT-licensed Omarchy v4.0.4 plugins/agents/Panel.qml.
// See Omarchy-LICENSE. Shibumi retains its own data, selection and lifecycle.
ShibumiPanel {
  id: panel

  required property var ownerWidget
  required property var aiService
  readonly property var provider: aiService ? aiService.selectedProvider : null
  readonly property string providerId: provider?.providerId ?? ""
  readonly property string family: bar ? bar.fontFamily : Commons.Style.font.family
  readonly property bool canManage: !!aiService?.accountCommands && aiService.supportsAccounts(provider)
  property bool managing: false
  onProviderIdChanged: managing = false
  onCanManageChanged: if (!canManage) managing = false
  onManagingChanged: if (!managing) keyCatcher.forceActiveFocus()
  readonly property int renderedProviderCount: providerTabs.count
  readonly property var limitWindows: aiService ? aiService.limitWindows(provider) : []
  readonly property var headline: aiService ? aiService.bindingWindow(provider) : null
  readonly property bool headlineAlarm: !!headline && headline.percent >= 90
  readonly property bool balanceVisible: balanceSection.visible
  readonly property var balance: provider && provider.balance
    && typeof provider.balance.remaining === "number" && isFinite(provider.balance.remaining)
    && provider.balance.remaining >= 0 ? provider.balance : null
  readonly property real balanceRatio: balance && typeof balance.funded === "number"
    && isFinite(balance.funded) && balance.funded > 0 ? Math.min(1, balance.remaining / balance.funded) : -1
  readonly property string balanceDetail: balanceRatio >= 0 && typeof balance.spent === "number"
    && isFinite(balance.spent) && balance.spent >= 0
    ? money(balance.spent) + " spent of " + money(balance.funded) + " funded" + (balance.estimated === true ? " · estimated" : "") : ""
  readonly property bool primaryUsageVisible: limitWindows.length > 0
  readonly property bool secondaryUsageVisible: limitWindows.length > 1
  readonly property var days: provider ? provider.recentDays || [] : []
  readonly property int renderedDayCount: days.length
  // Omarchy's legacy recentDays.messageCount field contains token totals, not messages.
  readonly property var weekDays: Array.from({length: 7}, (_, i) => {
    const date = dayKey(i - 6), day = days.find(entry => entry.date === date)
    return {date: date, messageCount: day ? day.messageCount : null}
  })
  readonly property int reportedDays: weekDays.filter(day => day.messageCount !== null).length
  readonly property real messageTotal: weekDays.reduce((sum, day) => sum + (day.messageCount || 0), 0)
  readonly property real messageMax: Math.max(1, ...weekDays.map(day => day.messageCount || 0))
  function dayKey(offset) {
    const date = new Date(nowMs); date.setDate(date.getDate() + offset)
    return Qt.formatDateTime(date, "yyyy-MM-dd")
  }
  readonly property bool clockRunning: panelClock.running
  property double nowMs: Date.now()
  onOpenChanged: if (open) {
    nowMs = Date.now()
    if (aiService && typeof aiService.panelOpened === "function") aiService.panelOpened()
  } else managing = false
  property Timer presentationClock: Timer {
    id: panelClock
    interval: 30000; repeat: true; running: panel.open
    onTriggered: panel.nowMs = Date.now()
  }
  readonly property bool limitsUnavailableVisible: limitsUnavailable.visible
  readonly property var providerModels: provider
    && Array.isArray(provider.models) ? provider.models : []
  readonly property int renderedModelCount: modelRepeater.count
  readonly property bool providerReady: provider && provider.ready !== undefined
    ? provider.ready === true : true
  readonly property string providerStatusLabel: provider && aiService
    && typeof aiService.providerStatusText === "function"
    ? aiService.providerStatusText(provider)
    : providerReady ? "live" : "stale"
  readonly property bool providerHasUsage: provider
    && (Number(provider.rateLimitPercent) >= 0
      || Number(provider.secondaryRateLimitPercent) >= 0)
  readonly property bool providerHasCurrentData: provider && aiService
    && typeof aiService.providerHasCurrentData === "function"
    ? aiService.providerHasCurrentData(provider)
    : provider && (providerHasUsage
      || Number(provider.todayTotalTokens) > 0
      || Number(provider.todayPrompts) > 0
      || Number(provider.todaySessions) > 0
      || providerModels.length > 0)
  readonly property string providerEmptyStateText: !provider
    ? "No supported AI usage data was found."
    : providerHasCurrentData ? ""
      : aiService && typeof aiService.providerCurrentDataMessage === "function"
        ? aiService.providerCurrentDataMessage(provider)
        : String(provider.authHelpText || "")
          || "No current usage or limit data."

  owner: ownerWidget
  open: ownerWidget.opened
  focusTarget: keyCatcher
  contentWidth: fittedContentWidth(Commons.Style.space(380))
  contentHeight: fittedContentHeight(accountPage.item?.desiredHeight ?? contentColumn.implicitHeight,
    Commons.Style.space(640))

  function moveProvider(direction) {
    if (aiService) aiService.cycleTool(direction)
  }

  function resetText(timestamp) {
    return provider && aiService
      ? aiService.resetText(provider, timestamp, nowMs) : ""
  }

  function paceText(limit) {
    const label = String(limit.label || "") + " " + String(limit.title || "")
    const match = /\b(\d+(?:\.\d+)?)\s*-?\s*(hours?|h|days?|d)\b/i.exec(label)
    const span = match ? Number(match[1]) * (/^h/i.test(match[2]) ? 3600000 : 86400000)
      : /\bweekly\b/i.test(label) ? 604800000 : /\bmonthly\b/i.test(label) ? 2592000000 : 0
    const remaining = Date.parse(limit.resetsAt) - nowMs, elapsed = span - remaining
    return providerReady && span > 0 && remaining > 0 && elapsed > 0
      ? "Pace: " + (limit.percent / 100 * span / elapsed).toFixed(1) + "×" : ""
  }

  function dayLabel(date) {
    const day = new Date(date + "T00:00:00"), today = new Date(nowMs)
    return day.toDateString() === today.toDateString() ? "Today"
      : ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"][day.getDay()] || date
  }

  function money(value) {
    const currency = String(balance ? balance.currency || "USD" : "USD")
    return ({USD: "$", EUR: "€", GBP: "£"}[currency] || currency + " ") + Number(value).toFixed(2)
  }

  function providerTabLabel(providerValue) {
    if (!providerValue) return "AI"
    const id = String(providerValue.providerId || "")
    if (id === "claude") return "Claude"
    if (id === "codex") return "Codex"
    if (id === "opencode") return "OpenCode"
    return String(providerValue.providerName || id || "AI")
  }

  function providerHeading(providerValue) {
    if (!providerValue) return "AI"
    const id = String(providerValue.providerId || "")
    if (id === "claude") return "Claude Code"
    if (id === "codex") return "OpenAI Codex"
    if (id === "opencode") return "OpenCode"
    return String(providerValue.providerName || id || "AI")
  }

  function tierLabel(providerValue) {
    if (!providerValue) return ""
    return aiService && typeof aiService.displayTierLabel === "function"
      ? aiService.displayTierLabel(providerValue.tierLabel)
      : String(providerValue.tierLabel || "")
  }

  function displayPercent(providerValue, value) {
    return aiService && typeof aiService.displayPercent === "function"
      ? aiService.displayPercent(providerValue, value) : Number(value)
  }

  Ui.PanelKeyCatcher {
    id: keyCatcher
    anchors.fill: parent
    blocked: accountPage.item?.editing ?? false
    onCloseRequested: {
      if (panel.managing) panel.managing = false
      else panel.ownerWidget.close()
    }
    onTabRequested: function(direction) { panel.ownerWidget.switchPanel(direction) }
    onMoveRequested: function(dx, _dy) { if (dx !== 0 && !panel.managing) panel.moveProvider(dx) }
    onTextKey: function(text) {
      if (text.toLowerCase() === "a" && footer.visible) panel.managing = true
      if (text.toLowerCase() === "r" && panel.aiService) panel.aiService.refreshAll(true)
    }

    Loader {
      id: accountPage
      active: panel.managing
      anchors.fill: parent
      sourceComponent: AccountsPage { panel: panel; onBack: panel.managing = false }
    }
    Flickable {
      id: scroller
      visible: !panel.managing
      anchors.fill: parent
      contentWidth: width
      contentHeight: contentColumn.implicitHeight
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      interactive: contentHeight > height

      Column {
        id: contentColumn
        width: scroller.width
        spacing: Commons.Style.space(7)

        Presentation.PanelHead {
          id: head
          panel: panel
          title: panel.provider ? panel.providerHeading(panel.provider) : "AI USAGE"
          status: [panel.tierLabel(panel.provider), panel.aiService?.refreshing ? "Refreshing…"
            : panel.provider ? panel.provider.usageStatusText || panel.providerStatusLabel : ""].filter(Boolean).join(" · ")
          value: panel.headline ? Math.round(panel.headline.percent) + "%" : "—"
          leading: Item {
            TintedImage {
              id: mark
              // Compensate for the transparent inset in the Antigravity viewBox.
              readonly property bool antigravity: panel.providerId === "agy"
              x: antigravity ? -width / 20 : 0
              anchors.verticalCenter: parent.verticalCenter
              width: Commons.Style.space(panel.providerId === "opencode" ? 18 : antigravity ? 16 : 14)
              height: panel.providerId === "opencode" ? Commons.Style.space(12) : width
              candidates: panel.providerId === "opencode" ? [Qt.resolvedUrl("assets/opencode-mark.svg")]
                : panel.ownerWidget.markCandidates ?? []
              sourceSize: panel.providerId === "opencode" ? Qt.size(20, 12) : Qt.size(56, 56)
              tint: panel.controlAccent
            }
            Presentation.PanelGlyph {
              anchors.fill: parent
              visible: !mark.resolvedSource.toString()
              text: panel.providerId === "claude" ? "\udb85\ude7a" : "smart_toy"
              font.family: panel.providerId === "claude" ? panel.family : "Material Symbols Rounded"
              font.pixelSize: Commons.Style.font.heading; color: panel.controlAccent
            }
          }
        }

        Row {
          id: providerRow
          visible: providerTabs.count > 1
          width: parent.width
          height: Commons.Style.space(28)
          spacing: Commons.Style.space(6)

          Repeater {
            id: providerTabs
            model: panel.aiService ? panel.aiService.providers : []

            Rectangle {
              id: providerTab
              required property var modelData
              readonly property bool selected:
                panel.aiService.selectedTool === modelData.providerId
              readonly property bool hovered: tabMouse.containsMouse
              width: Math.max(0, (providerRow.width - (providerTabs.count - 1) * providerRow.spacing) / Math.max(1, providerTabs.count))
              height: parent.height
              radius: panel.lightHost ? Commons.Style.space(6) : panel.renderedSurfaceRadius
              color: selected ? panel.controlActiveFillColor
                : hovered ? panel.controlHoverFillColor : panel.controlFillColor
              border.width: panel.controlBorderWidth
              border.color: selected || hovered ? panel.controlAccent
                : panel.controlBorderColor

              Behavior on color { ColorAnimation { duration: 100 } }
              Behavior on border.color { ColorAnimation { duration: 100 } }

              Text {
                anchors.fill: parent; anchors.margins: Commons.Style.space(6)
                horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight; textFormat: Text.PlainText
                text: panel.providerTabLabel(providerTab.modelData)
                color: providerTab.selected || providerTab.hovered
                  ? panel.controlAccent : panel.controlForeground
                font.family: panel.bar ? panel.bar.fontFamily
                  : Commons.Style.font.family
                font.pixelSize: Commons.Style.font.bodySmall
                font.weight: providerTab.selected ? Font.Medium : Font.Normal
                renderType: Text.NativeRendering
              }

              MouseArea {
                id: tabMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: panel.aiService.selectTool(providerTab.modelData.providerId)
              }
            }
          }
        }

        Rectangle {
          width: parent.width
          height: 1
          color: panel.dividerColor
        }

        Text {
          visible: panel.providerEmptyStateText !== "" && !panel.balance
          width: parent.width
          text: panel.providerEmptyStateText; textFormat: Text.PlainText
          wrapMode: Text.WordWrap
          color: panel.controlMutedHigh
          font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
          font.pixelSize: Commons.Style.font.bodySmall
          renderType: Text.NativeRendering
        }

        DetailRow { visible: panel.limitWindows.length > 0; label: "LIMITS"; value: ""; textSize: Commons.Style.font.caption }
        Repeater {
          model: panel.limitWindows
          delegate: Column {
            id: windowRow
            required property var modelData
            width: contentColumn.width
            spacing: Commons.Style.space(4)
            UsageRow {
              label: windowRow.modelData.title
              value: windowRow.modelData.percent
              dimmed: !panel.providerReady
            }
            DetailRow {
              label: panel.resetText(windowRow.modelData.resetsAt) ? "Resets in" : ""
              value: [panel.resetText(windowRow.modelData.resetsAt), panel.paceText(windowRow.modelData)].filter(Boolean).join(" · ")
              visible: value !== ""; wrapValue: true
            }
          }
        }
        DetailRow {
          id: limitsUnavailable
          visible: panel.provider && !panel.providerHasUsage && !panel.balance
          label: "Limits"
          value: "Unavailable"
        }
        Rectangle { visible: panel.primaryUsageVisible; width: parent.width; height: 1; color: panel.dividerColor }
        DetailRow { visible: !!panel.provider; label: "TODAY"; value: ""; textSize: Commons.Style.font.caption }
        Grid {
          id: metrics
          visible: !!panel.provider; width: parent.width
          columns: 4; columnSpacing: Commons.Style.space(4)
          Repeater {
            model: [{label:"Today tokens",value:panel.provider && panel.aiService ? panel.aiService.formatTokens(panel.provider.todayTotalTokens || 0) : "—"},
              {label:"Prompts",value:panel.provider ? panel.provider.todayPrompts || 0 : "—"}, {label:"Sessions",value:panel.provider ? panel.provider.todaySessions || 0 : "—"},
              {label:"7D tokens",value:panel.reportedDays && panel.aiService ? panel.aiService.formatTokens(panel.messageTotal) : "—"}]
            Column {
              required property var modelData
              width: (metrics.width - 3 * metrics.columnSpacing) / 4; spacing: Commons.Style.space(3)
              Text { text: String(modelData.value); color: panel.controlForeground; font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family; font.pixelSize: Commons.Style.font.subtitle; renderType: Text.NativeRendering }
              Text { text: modelData.label; color: panel.controlMutedHigh; font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family; font.pixelSize: Commons.Style.font.caption; renderType: Text.NativeRendering }
            }
          }
        }
        Column {
          visible: panel.reportedDays > 0; width: parent.width; spacing: Commons.Style.space(4)
          DetailRow { label: "TOKENS · LAST 7 DAYS"; value: panel.reportedDays < 7 ? panel.reportedDays + "/7 days reported" : ""; textSize: Commons.Style.font.caption }
          Canvas {
            width: parent.width; height: Commons.Style.space(38)
            readonly property var values: panel.weekDays
            readonly property color ink: panel.controlForeground
            onValuesChanged: requestPaint()
            onInkChanged: requestPaint()
            onWidthChanged: requestPaint()
            Component.onCompleted: requestPaint()
            onPaint: {
              const g = getContext("2d"), step = width / 7; g.clearRect(0, 0, width, height)
              g.fillStyle = Commons.Util.alpha(ink, 0.08); g.strokeStyle = Commons.Util.alpha(ink, 0.5); g.lineWidth = 1
              for (let i = 0; i < 7; i++) {
                if (values[i].messageCount === null) continue // Missing days remain gaps, never fabricated zeroes.
                const y = height - 1 - values[i].messageCount / panel.messageMax * (height - 4)
                g.fillRect(i * step, y, step, height - y); g.beginPath(); g.moveTo(i * step, y); g.lineTo((i + 1) * step, y)
                if (i < 6 && values[i + 1].messageCount !== null) g.lineTo((i + 1) * step, height - 1 - values[i + 1].messageCount / panel.messageMax * (height - 4))
                g.stroke()
              }
            }
          }
          Row {
            width: parent.width
            Repeater {
              model: panel.weekDays
              Column {
                required property var modelData
                width: contentColumn.width / 7; spacing: Commons.Style.space(2)
                Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: modelData.messageCount === null ? "—" : panel.aiService.formatTokens(modelData.messageCount); color: panel.controlForeground; font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family; font.pixelSize: Commons.Style.font.bodySmall; renderType: Text.NativeRendering }
                Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: panel.dayLabel(modelData.date); color: panel.controlMutedHigh; font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family; font.pixelSize: Commons.Style.font.bodySmall; renderType: Text.NativeRendering }
              }
            }
          }
        }
        Column {
          id: balanceSection
          visible: !!panel.balance
          width: parent.width; spacing: Commons.Style.space(6)
          DetailRow { label: "BALANCE"; value: ""; textSize: Commons.Style.font.caption }
          DetailRow { label: "Prepaid credits"; value: panel.balance ? panel.money(panel.balance.remaining) : "" }
          Rectangle {
            width: parent.width; height: Commons.Style.space(4); radius: height / 2
            visible: panel.balanceRatio >= 0
            color: panel.controlActiveFillColor
            Rectangle {
              height: parent.height; radius: parent.radius
              width: parent.width * Math.max(0, panel.balanceRatio)
              color: width <= parent.width * 0.1 ? Commons.Color.urgent : panel.controlForeground
            }
          }
        }
        DetailRow { visible: panel.balanceDetail !== ""; label: ""; value: panel.balanceDetail; wrapValue: true }
        Column {
          id: otherAccounts
          width: parent.width; spacing: Commons.Style.space(7)
          visible: accountRepeater.count > 0
          DetailRow { label: "OTHER ACCOUNTS"; value: ""; textSize: Commons.Style.font.caption }
          Repeater {
            id: accountRepeater
            // Preserve the read-only view on hosts without account commands.
            model: panel.canManage ? [] : (panel.provider?.accounts ?? []).slice(0, 16).filter(a => !a.active)
            Column {
              id: accountRow
              required property var modelData
              width: otherAccounts.width; spacing: Commons.Style.space(4)
              Row {
                width: parent.width; spacing: Commons.Style.space(6)
                Text {
                  width: Math.min(implicitWidth, Math.max(0, parent.width - accountPlan.width - parent.spacing))
                  text: accountRow.modelData.label; textFormat: Text.PlainText; elide: Text.ElideRight
                  color: panel.controlForeground
                  font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
                  font.pixelSize: Commons.Style.font.bodySmall; font.weight: Font.DemiBold
                  renderType: Text.NativeRendering
                }
                Text {
                  id: accountPlan
                  width: Math.min(implicitWidth, parent.width / 2)
                  text: accountRow.modelData.plan ? "· " + accountRow.modelData.plan : ""; textFormat: Text.PlainText; elide: Text.ElideRight
                  color: panel.controlMutedHigh
                  font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
                  font.pixelSize: Commons.Style.font.bodySmall; renderType: Text.NativeRendering
                }
              }
              Grid {
                id: accountLimits
                width: accountRow.width; columns: 2
                columnSpacing: Commons.Style.space(12); rowSpacing: Commons.Style.space(4)
                Repeater {
                  model: panel.aiService.limitWindows({limits: accountRow.modelData.limits, backend: panel.provider.backend})
                  UsageRow {
                    required property var modelData
                    width: (accountLimits.width - accountLimits.columnSpacing) / 2
                    label: modelData.title; value: modelData.percent; dimmed: accountRow.modelData.stale
                  }
                }
              }
              Text {
                visible: accountRow.modelData.limits.length === 0; text: "Unavailable"
                color: panel.controlMutedHigh
                font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
                font.pixelSize: Commons.Style.font.bodySmall; renderType: Text.NativeRendering
              }
            }
          }
        }
        DetailRow {
          visible: panel.provider && Number(panel.provider.windowTokens) > 0
          label: panel.provider && String(panel.provider.providerId || "")
            === "opencode" ? "5h tokens" : "Tokens"
          value: visible && panel.aiService
            ? panel.aiService.formatTokens(panel.provider.windowTokens) : ""
        }
        DetailRow {
          visible: panel.provider && Number(panel.provider.hourlyTokens) > 0
          label: panel.provider && String(panel.provider.providerId || "")
            === "opencode" ? "1h rate" : "Rate"
          value: visible && panel.aiService
            ? panel.aiService.formatTokens(panel.provider.hourlyTokens) + "/h" : ""
        }
        DetailRow {
          visible: panel.provider && String(panel.provider.latestModel || "") !== ""
          label: panel.provider && String(panel.provider.providerId || "")
            === "opencode" ? "Latest today" : "Latest"
          value: panel.provider ? String(panel.provider.latestModel || "") : ""
        }

        Item {
          visible: panel.providerModels.length > 0
          width: parent.width
          height: visible ? Commons.Style.space(16) : 0

          Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "TOKENS BY MODEL"
            color: panel.controlMutedHigh
            font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
            font.pixelSize: Commons.Style.font.caption
            font.letterSpacing: 1
            renderType: Text.NativeRendering
          }
          Text {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: panel.provider && String(panel.provider.providerId || "")
              === "opencode" ? "today" : panel.provider && panel.provider.backend === "omarchy.agents" ? "all time" : "recent"
            color: panel.controlMuted
            font.family: panel.family; font.pixelSize: Commons.Style.font.caption
            anchors.rightMargin: -head.bearing
          }
        }

        Repeater {
          id: modelRepeater
          model: panel.providerModels
          delegate: ModelUsageRow {
            required property var modelData
            width: contentColumn.width
            entry: modelData
          }
        }
        Rectangle { visible: panel.canManage && !modelRepeater.count; width: parent.width; height: 1; color: panel.dividerColor }
        Item {
          id: footer
          visible: panel.canManage
          width: parent.width; height: Commons.Style.space(24)
          activeFocusOnTab: true
          Accessible.role: Accessible.Button; Accessible.name: "Accounts"
          Accessible.onPressAction: panel.managing = true
          Keys.onSpacePressed: panel.managing = true
          Keys.onReturnPressed: panel.managing = true
          Keys.onEnterPressed: panel.managing = true
          Presentation.PanelGlyph {
            width: head.slot; height: parent.height; text: "person"
            font.pixelSize: Commons.Style.font.iconLarge
            color: panel.controlForeground
          }
          Text {
            id: accountsLabel
            x: head.textX; leftPadding: head.bearing; height: parent.height; verticalAlignment: Text.AlignVCenter
            text: "Accounts"; font.family: panel.family; font.pixelSize: Commons.Style.font.bodySmall
            color: footerMouse.containsMouse || footer.activeFocus ? panel.controlAccent : panel.controlForeground
          }
          Text {
            anchors.left: accountsLabel.right; anchors.leftMargin: head.gutter; anchors.right: arrow.left
            height: parent.height; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignRight
            text: {
              const rows = panel.provider?.accounts ?? [], active = rows.find(a => a.active)
              return !active ? "Add account" : active.label + (rows.length > 1 ? " · " + (rows.length - 1) + " more" : "")
            }
            textFormat: Text.PlainText; elide: Text.ElideRight
            font.family: panel.family; font.pixelSize: Commons.Style.font.caption; color: panel.controlMutedHigh
          }
          Presentation.PanelGlyph {
            id: arrow
            anchors.right: parent.right; width: head.slot; height: parent.height
            text: "chevron_right"; inkAlignment: Text.AlignRight; color: panel.controlMutedHigh
            font.pixelSize: Commons.Style.font.display
          }
          MouseArea {
            id: footerMouse
            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: panel.managing = true
          }
        }
      }
    }
  }

  component UsageRow: Item {
    id: usageRow
    required property string label
    required property real value
    property bool dimmed: false
    readonly property color usageColor: dimmed ? panel.controlMuted
      : value >= 90 ? Commons.Color.urgent : panel.controlForeground
    width: parent.width
    height: Commons.Style.space(24)

    Text {
      id: usageLabel
      anchors.left: parent.left
      anchors.top: parent.top
      text: usageRow.label
      textFormat: Text.PlainText
      width: parent.width - usageValue.width - Commons.Style.space(8)
      elide: Text.ElideRight
      color: panel.controlMutedHigh
      font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
      font.pixelSize: Commons.Style.font.bodySmall
      font.letterSpacing: 1
      renderType: Text.NativeRendering
    }

    Text {
      id: usageValue
      anchors.right: parent.right
      anchors.top: parent.top
      text: Math.round(usageRow.value) + "%"
      color: usageRow.usageColor
      font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
      font.pixelSize: Commons.Style.font.bodySmall
      font.weight: Font.Medium
      renderType: Text.NativeRendering
    }

    Rectangle {
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.bottom: parent.bottom
      height: Commons.Style.space(4)
      radius: height / 2
      color: Commons.Util.alpha(panel.controlAccent, 0.15)
      Rectangle {
        width: parent.width * Math.max(0, Math.min(100, usageRow.value)) / 100
        height: parent.height
        radius: height / 2
        color: usageRow.usageColor
        Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
      }
    }
  }

  component DetailRow: Row {
    id: detail
    required property string label
    required property string value
    property bool wrapValue: false
    property int textSize: Commons.Style.font.bodySmall
    width: parent.width
    height: wrapValue ? Math.max(Commons.Style.space(16), detailValue.implicitHeight)
      : Commons.Style.space(16)

    Presentation.PanelGlyph {
      width: parent.width * 0.45
      text: parent.label
      color: panel.controlMutedHigh
      font.family: panel.family; font.pixelSize: parent.textSize
    }
    Presentation.PanelGlyph {
      id: detailValue
      // Wrapped or elided values need normal layout, not a whole-ink shift.
      barText: natural.advanceWidth <= width
      TextMetrics {
        id: natural
        text: detail.value; font.family: panel.family; font.pixelSize: detail.textSize
      }
      inkAlignment: barText ? Text.AlignRight : 0
      width: parent.width * 0.55
      wrapMode: parent.wrapValue ? Text.WordWrap : Text.NoWrap
      horizontalAlignment: barText ? Text.AlignLeft : Text.AlignRight
      elide: Text.ElideLeft
      text: parent.value; textFormat: Text.PlainText
      color: panel.controlForeground
      font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
      font.pixelSize: parent.textSize
    }
  }

  component ModelUsageRow: Item {
    id: modelRow
    required property var entry
    property bool daily: false
    height: Commons.Style.space(22)
    readonly property real percent: Math.max(0, Math.min(100,
      Number(entry && entry.pct) || 0))

    Presentation.PanelGlyph {
      id: modelName
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      width: modelRow.daily ? Commons.Style.space(52) : parent.width * 0.68
      text: String(modelRow.entry && modelRow.entry.name || "")
      textFormat: Text.PlainText
      elide: Text.ElideRight
      color: panel.controlForeground
      font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
      font.pixelSize: Commons.Style.font.bodySmall
      font.weight: Font.Medium
    }

    Presentation.PanelGlyph {
      id: modelValue
      inkAlignment: Text.AlignRight
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      text: String(modelRow.entry && modelRow.entry.totalLabel || "")
      color: panel.controlAccent
      font.family: panel.bar ? panel.bar.fontFamily : Commons.Style.font.family
      font.pixelSize: Commons.Style.font.bodySmall
      font.weight: Font.Medium
    }

    Rectangle {
      z: -1
      anchors.left: modelRow.daily ? modelName.right : parent.left
      anchors.right: modelRow.daily ? modelValue.left : parent.right
      anchors.margins: modelRow.daily ? Commons.Style.space(8) : 0
      anchors.verticalCenter: parent.verticalCenter
      height: Commons.Style.space(2); anchors.verticalCenterOffset: Commons.Style.space(10)
      radius: 0
      color: Commons.Util.alpha(panel.controlAccent, 0.14)

      Rectangle {
        width: parent.width * modelRow.percent / 100
        height: parent.height
        radius: height / 2
        color: modelRow.daily ? panel.controlForeground : panel.controlAccent
        Behavior on width { NumberAnimation { duration: 300 } }
      }
    }

    MouseArea { id: modelHover; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton }
    Presentation.ShibumiPillToolTip {
      panel: panel
      visible: !modelRow.daily && modelHover.containsMouse && text !== ""
      text: modelRow.entry && modelRow.entry.detail !== undefined ? modelRow.entry.detail
        : "I " + String(modelRow.entry && modelRow.entry.inputLabel || "0")
        + "  O " + String(modelRow.entry && modelRow.entry.outputLabel || "0")
        + (String(modelRow.entry && modelRow.entry.reasoningLabel || "0") !== "0"
          ? "  R " + String(modelRow.entry.reasoningLabel) : "")
        + (String(modelRow.entry && modelRow.entry.cacheReadLabel || "0") !== "0"
          ? "  CR " + String(modelRow.entry.cacheReadLabel) : "")
        + (String(modelRow.entry && modelRow.entry.cacheWriteLabel || "0") !== "0"
          ? "  CW " + String(modelRow.entry.cacheWriteLabel) : "")
        + (String(modelRow.entry && modelRow.entry.todayLabel || "0") !== "0"
          ? "  today " + String(modelRow.entry.todayLabel) : "")
    }
  }
}
