pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons as Commons
import "../hancore.shibumi.state/lib/presentation" as Presentation

Column {
  id: page
  required property var panel
  readonly property var service: panel.aiService
  readonly property var accounts: panel.provider?.accounts ?? []
  property string removing: ""
  property bool naming: false
  readonly property bool editing: name.activeFocus
  property string error: ""
  signal back()
  readonly property real desiredHeight: head.height + 1 + add.height + 3 * spacing
    + (feedback.visible ? feedback.height + spacing : 0) + Math.max(0, accounts.length - 1) * spacing
    + accounts.reduce((sum, a) => sum + 2 * spacing + Commons.Style.space(32)
      + Math.max(1, a.limits.length) * (head.gutter + Commons.Style.space(14)), 0)
  spacing: Commons.Style.space(8)
  onAccountsChanged: removing = ""

  function act(kind, target) {
    if (!service.accountAction(kind, panel.providerId, target)) {
      error = "Account action unavailable. Check the name or refresh."
      return
    }
    removing = ""; error = ""; naming = false; name.clear()
    if (kind === "add") panel.ownerWidget.close()
    else panel.focusTarget.forceActiveFocus()
  }

  Presentation.PanelHead {
    id: head
    panel: page.panel
    title: "Accounts"
    status: page.panel.providerHeading(page.panel.provider) + " · " + page.accounts.length
      + (page.accounts.length === 1 ? " account" : " accounts")
    leading: Presentation.PanelAction {
      panel: page.panel; label: "Back"; icon: "chevron_left"; current: true
      onClicked: page.back()
    }
  }
  Rectangle { width: parent.width; height: 1; color: page.panel.dividerColor }
  ListView {
    id: list
    width: parent.width
    height: Math.max(0, page.height - head.height - 1 - add.height - 3 * page.spacing
      - (feedback.visible ? feedback.height + page.spacing : 0))
    clip: true; boundsBehavior: Flickable.StopAtBounds
    spacing: page.spacing
    model: page.accounts
    delegate: Rectangle {
      id: card
      required property var modelData
      readonly property bool confirming: !!page.removing && page.removing === modelData.id
      width: list.width; height: body.implicitHeight + 2 * body.y
      radius: page.panel.controlRadius
      border.width: page.panel.controlBorderWidth
      border.color: modelData.active ? page.panel.controlAccent : page.panel.controlBorderColor
      color: modelData.active ? page.panel.controlActiveFillColor : "transparent"
      Column {
        id: body
        x: page.spacing; y: page.spacing; width: parent.width - 2 * x; spacing: head.gutter
        Item {
          width: parent.width; height: Commons.Style.space(32)
          Column {
            width: Math.max(0, controls.x - head.gutter)
            Line {
              width: parent.width; height: Commons.Style.space(18)
              text: card.modelData.label; font.weight: Font.DemiBold
              font.pixelSize: Commons.Style.font.bodySmall; color: page.panel.controlForeground
            }
            Line {
              width: parent.width
              text: [card.modelData.plan, card.modelData.stale ? "stale" : ""].filter(Boolean).join(" · ") || "—"
            }
          }
          Row {
            id: controls
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            spacing: head.gutter
            Line { visible: card.modelData.active; text: "In use"; color: page.panel.controlAccent }
            Presentation.PanelAction {
              panel: page.panel; visible: !card.modelData.active
              enabled: !!card.modelData.id && !page.service.accountBusy
              label: card.confirming ? "Cancel" : "Use"
              onClicked: {
                if (card.confirming) page.removing = ""
                else page.act("use", card.modelData.id)
              }
            }
            Presentation.PanelAction {
              panel: page.panel; visible: !card.modelData.active
              enabled: !!card.modelData.id && !page.service.accountBusy
              label: card.confirming ? "Remove" : "Remove account"
              icon: card.confirming ? "" : "close"
              onClicked: {
                if (card.confirming) page.act("remove", card.modelData.id)
                else page.removing = card.modelData.id
              }
            }
          }
        }
        Line { visible: !card.modelData.limits.length; text: "Limits unavailable" }
        Repeater {
          model: page.service.limitWindows(card.modelData)
          delegate: Row {
            id: limit
            required property var modelData
            width: body.width; spacing: head.gutter
            Line { width: Commons.Style.space(82); text: limit.modelData.title }
            Rectangle {
              width: parent.width - Commons.Style.space(120) - 2 * parent.spacing
              height: Commons.Style.space(3); radius: height / 2
              anchors.verticalCenter: parent.verticalCenter
              color: page.panel.controlBorderColor
              Rectangle {
                width: parent.width * limit.modelData.percent / 100
                height: parent.height; radius: parent.radius
                color: card.modelData.stale ? page.panel.controlMuted
                  : limit.modelData.percent >= 90 ? Commons.Color.urgent : page.panel.controlAccent
              }
            }
            Presentation.PanelGlyph {
              width: Commons.Style.space(38); height: Commons.Style.space(14)
              inkAlignment: Text.AlignRight; text: Math.round(limit.modelData.percent) + "%"
              color: page.panel.controlForeground; font.family: page.panel.family; font.pixelSize: Commons.Style.font.caption
            }
          }
        }
      }
    }
  }
  Line {
    id: feedback
    visible: !!text; width: parent.width; color: page.panel.controlForeground
    text: page.error || (page.service.accountBusy ? "Working…"
      : page.service.accountErrorFor === page.panel.providerId ? "Account action failed. Try again." : "")
  }
  Row {
    id: add
    width: parent.width; spacing: head.gutter
    Rectangle {
      visible: page.naming
      width: parent.width - submit.width - cancel.width - 2 * parent.spacing
      height: submit.height; radius: page.panel.controlRadius
      color: page.panel.controlFillColor; border.color: page.panel.controlAccent
      TextInput {
        id: name
        anchors.fill: parent; anchors.margins: head.gutter
        maximumLength: 64; clip: true; verticalAlignment: TextInput.AlignVCenter
        font.family: page.panel.family; font.pixelSize: Commons.Style.font.bodySmall
        color: page.panel.controlForeground; Accessible.name: "Account name"
        onAccepted: submit.activate()
        Keys.onEscapePressed: page.back()
        Line { visible: !name.text; text: "Account name"; anchors.verticalCenter: parent.verticalCenter }
      }
    }
    Presentation.PanelAction {
      id: cancel
      visible: page.naming; panel: page.panel; label: "Cancel"
      onClicked: { page.naming = false; name.clear(); page.panel.focusTarget.forceActiveFocus() }
    }
    Presentation.PanelAction {
      id: submit
      panel: page.panel; label: "Add account"; current: true
      width: page.naming ? implicitWidth : parent.width
      enabled: !page.service.accountBusy && (!page.naming || !!name.text.trim())
      onClicked: {
        page.removing = ""
        if (page.accounts.length && !page.naming) { page.naming = true; name.forceActiveFocus() }
        else page.act("add", name.text)
      }
    }
  }

  component Line: Text {
    height: Commons.Style.space(14); verticalAlignment: Text.AlignVCenter
    font.family: page.panel.family; font.pixelSize: Commons.Style.font.caption
    color: page.panel.controlMutedHigh; textFormat: Text.PlainText; elide: Text.ElideRight
  }
}
