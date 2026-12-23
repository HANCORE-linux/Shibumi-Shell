pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Commons as Commons
import "Model.js" as Model
import "../hancore.shibumi.state/lib/presentation" as Presentation

Item {
  id: root

  required property var updateService
  required property var panel

  property string confirmAction: ""
  property string confirmThemeName: ""

  readonly property var themeStatus: updateService
    ? updateService.themeState : Model.emptyThemeState()
  readonly property var themes: themeStatus
    && Array.isArray(themeStatus.themes) ? themeStatus.themes : []
  readonly property var links: themeStatus?.linkedThemes || []
  readonly property string home: Quickshell.env("HOME")
  function linkedText(theme) {
    if (theme.state === "unreachable") return "not reachable"
    if (theme.state === "no-upstream") return "no remote branch"
    if (theme.state === "invalid") return "not checked"
    const parts = []
    if (theme.behind > 0) parts.push(theme.behind + " behind")
    if (theme.ahead > 0) parts.push(theme.ahead + " ahead")
    if (theme.state === "local-edits") parts.push("local edits")
    return parts.length ? parts.join(" · ") : "up to date"
  }
  readonly property var currentTheme: updateService
    ? updateService.currentTheme() : null
  readonly property bool actionIdle: updateService
    && updateService.actionKind === "" && !updateService.themeRefreshing
  readonly property color foreground: panel.controlForeground
  readonly property color dim: panel.controlMuted
  readonly property color urgent: panel.bar
    ? panel.bar.urgent : panel.controlAccent
  readonly property string fontFamily: panel.bar
    ? String(panel.bar.fontFamily || Commons.Style.font.family)
    : Commons.Style.font.family

  function summaryText() {
    if (!updateService) return "Update service is loading"
    if (updateService.themeRefreshing) return "Checking user Git themes…"
    if (updateService.themeError !== "") return updateService.themeError
    if (Number(themeStatus.checkedEpoch || 0) <= 0)
      return "User themes have not been checked"
    if (themeStatus.total === 0) return "No themes installed from Git"
    if (themeStatus.outdated === 0 && themeStatus.review === 0)
      return themeStatus.total + " user theme"
        + (themeStatus.total === 1 ? " is" : "s are") + " up to date"
    const parts = []
    if (themeStatus.actionable > 0)
      parts.push(themeStatus.actionable + " ready")
    if (themeStatus.blocked > 0)
      parts.push(themeStatus.blocked + " blocked")
    const otherReview = Math.max(0,
      Number(themeStatus.review || 0) - Number(themeStatus.blocked || 0))
    if (otherReview > 0)
      parts.push(otherReview + (otherReview === 1
        ? " needs review" : " need review"))
    return parts.join(" · ")
  }

  function stateLabel(theme) {
    if (!theme) return "unknown"
    if (updateService.actionName === theme.name) {
      if (updateService.actionKind === "remove") return "removing"
      if (updateService.actionKind === "reinstall") return "reinstalling"
      if (updateService.actionKind === "reapply") return "re-applying"
      return "updating"
    }
    if (theme.state === "update") return "ready"
    if (theme.state === "clean") return "clean"
    if (theme.state === "unreachable") return "offline"
    if (theme.state === "local-edits") {
      if (theme.reason === "untracked-conflict") return "conflict"
      if (theme.reason === "tracked-edits") return "edits"
      return "changes"
    }
    if (theme.state === "local-commits") return "commits"
    if (theme.state === "diverged") return "diverged"
    return "review"
  }

  function stateColor(theme) {
    if (!theme) return dim
    if (theme.state === "update") return panel.controlAccent
    if (theme.state === "clean") return dim
    if (theme.state === "unreachable" || theme.state === "invalid")
      return urgent
    return foreground
  }

  function canReview(theme) {
    return theme && Number(theme.behind || 0) > 0
      && String(theme.targetCommit || "") !== ""
  }

  function canUpdate(theme) {
    return theme && theme.state === "update"
      && String(theme.targetCommit || "") !== ""
  }

  function canReinstall(theme) {
    return theme && theme.current !== true && Model.canReinstallTheme(theme)
  }

  function canRemove(theme) {
    return theme && theme.current !== true
      && /^[A-Za-z0-9._-]+$/.test(String(theme.name || ""))
  }

  function openThemeReview(theme) {
    if (!updateService.viewThemeChanges(theme)) return false
    if (panel.ownerWidget
        && typeof panel.ownerWidget.close === "function")
      panel.ownerWidget.close()
    return true
  }

  function armAction(kind, theme) {
    if (!actionIdle || !theme) return
    confirmAction = String(kind || "")
    confirmThemeName = String(theme.name || "")
  }

  function cancelAction() {
    confirmAction = ""
    confirmThemeName = ""
  }

  function confirmActionFor(theme) {
    if (!theme || String(theme.name || "") !== confirmThemeName) return
    let started = false
    if (confirmAction === "reinstall")
      started = updateService.reinstallTheme(theme)
    else if (confirmAction === "remove")
      started = updateService.removeTheme(theme.name)
    if (started) cancelAction()
  }

  onThemesChanged: {
    if (confirmThemeName === "") return
    for (let index = 0; index < themes.length; index++)
      if (themes[index].name === confirmThemeName) return
    cancelAction()
  }

  implicitHeight: body.implicitHeight
  ColumnLayout {
    id: body
    anchors.fill: parent
    spacing: Commons.Style.space(7)

    ColumnLayout {
      Layout.fillWidth: true
      spacing: 1
      visible: (themeList.visible && (root.updateService.themeRefreshing || root.updateService.themeError !== ""))
        || !!root.themeStatus.degraded || root.updateService.actionStatus !== "" || root.updateService.actionError !== ""

      Text {
        Layout.fillWidth: true
        visible: themeList.visible && (root.updateService.themeRefreshing || root.updateService.themeError !== "")
        text: root.summaryText()
        color: root.updateService.themeError !== ""
          ? root.urgent : root.foreground
        font.family: root.fontFamily
        font.pixelSize: Commons.Style.font.bodySmall
        font.weight: root.themeStatus.actionable > 0
          ? Font.Medium : Font.Normal
        elide: Text.ElideRight
      }

      Text {
        Layout.fillWidth: true
        visible: !!root.themeStatus.degraded
        text: "Check incomplete"
        color: root.themeStatus.degraded ? root.urgent : root.dim
        font.family: root.fontFamily
        font.pixelSize: Commons.Style.font.caption
        elide: Text.ElideRight
      }

      Text {
        Layout.fillWidth: true
        visible: root.updateService.actionStatus !== ""
          || root.updateService.actionError !== ""
        text: root.updateService.actionError !== ""
          ? root.updateService.actionError : root.updateService.actionStatus
        color: root.updateService.actionError !== ""
          ? root.urgent : root.foreground
        font.family: root.fontFamily
        font.pixelSize: Commons.Style.font.caption
        elide: Text.ElideRight
      }
    }

    Item {
      Layout.fillWidth: true
      Layout.fillHeight: true
      Layout.preferredHeight: Commons.Style.space(themeList.visible
        ? 40 * root.themes.length + (root.confirmAction ? 24 : 0)
          + (root.links.length ? 24 + 40 * root.links.length : 0) : 64)

      ListView {
        id: themeList
        anchors.fill: parent
        anchors.rightMargin: overflowThumb.visible
          ? Commons.Style.space(7) : 0
        clip: true
        spacing: 0
        model: root.themes
        visible: root.themes.length + root.links.length > 0
        boundsBehavior: Flickable.StopAtBounds
        footer: Column {
          width: themeList.width
          spacing: Commons.Style.space(6)
          Rectangle {
            visible: root.links.length > 0 && root.themes.length > 0
            width: parent.width; height: 1; color: root.panel.dividerColor
          }
          Text {
            visible: root.links.length > 0
            text: "LINKED"; color: root.panel.controlMutedHigh
            leftPadding: -1 / (Window.window?.devicePixelRatio ?? 1)
            font.family: root.fontFamily; font.pixelSize: Commons.Style.font.caption; font.letterSpacing: 1
          }
          Repeater {
            model: root.links
            delegate: Item {
              id: link
              required property var modelData
              width: themeList.width; height: Commons.Style.space(34)
              Column {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(0, parent.width - status.width - Commons.Style.space(12))
                Text {
                  width: parent.width; height: Commons.Style.space(16)
                  text: link.modelData.name; textFormat: Text.PlainText; elide: Text.ElideRight
                  color: link.modelData.current ? root.panel.controlAccent : root.foreground
                  font.family: root.fontFamily; font.pixelSize: Commons.Style.font.bodySmall
                }
                Text {
                  width: parent.width; height: Commons.Style.space(14)
                  text: root.home && link.modelData.path.startsWith(root.home + "/")
                    ? "~" + link.modelData.path.slice(root.home.length) : link.modelData.path
                  textFormat: Text.PlainText; elide: Text.ElideMiddle; color: root.dim
                  font.family: root.fontFamily; font.pixelSize: Commons.Style.font.caption
                }
              }
              Text {
                id: status
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                text: root.linkedText(link.modelData)
                color: link.modelData.behind > 0 ? root.panel.controlAccent : root.dim
                font.family: root.fontFamily; font.pixelSize: Commons.Style.font.bodySmall
              }
            }
          }
        }

        delegate: Item {
          id: themeRow
          required property var modelData
          required property int index
          width: ListView.view.width
          height: Commons.Style.space(confirming ? 64 : 40)
          readonly property bool confirming:
            root.confirmThemeName === modelData.name
              && root.confirmAction !== ""

          Row {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: Commons.Style.space(40)
            spacing: Commons.Style.space(8)

            Column {
              width: Math.max(0, parent.width - actions.width - badge.width - 2 * parent.spacing)
              anchors.verticalCenter: parent.verticalCenter
              Text {
                width: parent.width; height: Commons.Style.space(16)
                text: modelData.name; textFormat: Text.PlainText; elide: Text.ElideRight
                color: modelData.current ? root.panel.controlAccent : root.foreground
                font.family: root.fontFamily; font.pixelSize: Commons.Style.font.bodySmall
                font.weight: modelData.current ? Font.Medium : Font.Normal
              }
              Text {
                width: parent.width; height: Commons.Style.space(14)
                text: modelData.behind > 0 ? modelData.behind + " behind"
                  : modelData.state === "clean" ? "up to date" : "—"
                color: behindMouse.containsMouse ? root.panel.controlAccent : root.dim
                font.family: root.fontFamily; font.pixelSize: Commons.Style.font.caption
                MouseArea {
                  id: behindMouse
                  anchors.fill: parent
                  hoverEnabled: enabled
                  enabled: root.canReview(modelData) && root.actionIdle
                  cursorShape: Qt.PointingHandCursor
                  onClicked: root.openThemeReview(modelData)
                }
              }
            }
            Rectangle {
              id: badge
              anchors.verticalCenter: parent.verticalCenter
              width: stateText.implicitWidth + Commons.Style.space(12); height: Commons.Style.space(18)
              color: "transparent"; radius: Commons.Style.space(4)
              border.color: modelData.state === "update" ? root.panel.controlAccent : root.panel.controlBorderColor
              Text {
                id: stateText
                anchors.centerIn: parent
                text: root.stateLabel(modelData); color: root.stateColor(modelData)
                font.family: root.fontFamily; font.pixelSize: Commons.Style.font.caption
              }
              HoverHandler { id: stateMouse }
              Presentation.ShibumiPanelToolTip {
                panel: root.panel; visible: stateMouse.hovered
                text: Model.themeStateDetail(modelData)
              }
            }
            Row {
              id: actions
              anchors.verticalCenter: parent.verticalCenter
              spacing: Commons.Style.space(3)

              PanelButton {
                width: Commons.Style.space(22)
                panel: root.panel
                iconText: "\uf06e"
                controlHeight: Commons.Style.space(20)
                horizontalPadding: 0
                enabled: root.canReview(modelData) && root.actionIdle
                tooltipText: enabled
                  ? "View pinned changes" : "No reviewed changes"
                onClicked: root.openThemeReview(modelData)
              }

              PanelButton {
                width: Commons.Style.space(52)
                panel: root.panel
                text: "update"
                selected: root.canUpdate(modelData)
                controlHeight: Commons.Style.space(20)
                horizontalPadding: Commons.Style.space(3)
                fontSize: Commons.Style.font.caption
                enabled: root.canUpdate(modelData) && root.actionIdle
                tooltipText: enabled
                  ? "Install the pinned commit"
                  : Model.themeStateDetail(modelData)
                onClicked: root.updateService.updateTheme(modelData)
              }

              PanelButton {
                width: Commons.Style.space(22)
                panel: root.panel
                iconText: "\uf2f9"
                controlHeight: Commons.Style.space(20)
                horizontalPadding: 0
                enabled: root.canReinstall(modelData) && root.actionIdle
                tooltipText: modelData.current
                  ? "Re-Apply the active theme below"
                  : enabled ? "Reinstall from recorded origin"
                    : "Theme origin cannot be verified"
                onClicked: root.armAction("reinstall", modelData)
              }

              PanelButton {
                width: Commons.Style.space(22)
                panel: root.panel
                iconText: "\ue872"
                materialIcon: true
                fontSize: 12
                destructive: true
                controlHeight: Commons.Style.space(20)
                horizontalPadding: 0
                enabled: root.canRemove(modelData) && root.actionIdle
                tooltipText: modelData.current
                  ? "Select another theme before removing this one"
                  : "Remove user theme"
                onClicked: root.armAction("remove", modelData)
              }
            }

          }

          Row {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: Commons.Style.space(24)
            visible: themeRow.confirming
            spacing: Commons.Style.space(5)

            Text {
              width: parent.width - cancelButton.width - confirmButton.width
                - parent.spacing * 2
              anchors.verticalCenter: parent.verticalCenter
              text: root.confirmAction === "remove"
                ? "Remove " + modelData.name + "?"
                : "Reinstall " + modelData.name + " from origin?"
              color: root.confirmAction === "remove"
                ? root.urgent : root.foreground
              font.family: root.fontFamily
              font.pixelSize: Commons.Style.font.caption
              elide: Text.ElideRight
            }

            PanelButton {
              id: cancelButton
              width: Commons.Style.space(62)
              panel: root.panel
              text: "Cancel"
              controlHeight: Commons.Style.space(20)
              fontSize: Commons.Style.font.caption
              onClicked: root.cancelAction()
            }

            PanelButton {
              id: confirmButton
              width: Commons.Style.space(72)
              panel: root.panel
              text: root.confirmAction === "remove" ? "Remove" : "Reinstall"
              primary: true
              destructive: root.confirmAction === "remove"
              controlHeight: Commons.Style.space(20)
              fontSize: Commons.Style.font.caption
              onClicked: root.confirmActionFor(modelData)
            }
          }

          Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 1
            visible: index < root.themes.length - 1
              && !themeRow.confirming
            color: Qt.rgba(root.foreground.r, root.foreground.g,
              root.foreground.b, 0.08)
          }
        }
      }

      Item {
        id: overflowThumb
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        width: Commons.Style.space(7)
        visible: themeList.contentHeight > themeList.height + 1

        Rectangle {
          width: themeDrag.containsMouse || themeDrag.pressed ? 5 : 3
          height: themeList.contentHeight > 0
            ? Math.max(Commons.Style.space(22),
              overflowThumb.height * overflowThumb.height
                / themeList.contentHeight) : 0
          x: (overflowThumb.width - width) / 2
          y: themeList.contentHeight > themeList.height
            ? (overflowThumb.height - height)
              * themeList.contentY
              / (themeList.contentHeight - themeList.height) : 0
          radius: width / 2
          color: Qt.rgba(root.foreground.r, root.foreground.g,
            root.foreground.b,
            themeDrag.containsMouse || themeDrag.pressed ? 0.5 : 0.28)
        }

        MouseArea {
          id: themeDrag
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          property real startY: 0
          property real startContentY: 0
          onPressed: function(mouse) {
            startY = mouse.y
            startContentY = themeList.contentY
          }
          onPositionChanged: function(mouse) {
            if (!pressed) return
            const scrollable = themeList.contentHeight - themeList.height
            if (scrollable <= 0) return
            themeList.contentY = Math.max(0, Math.min(scrollable,
              startContentY + (mouse.y - startY)
                * scrollable / Math.max(1, height)))
          }
        }
      }

      Column {
        anchors.centerIn: parent
        visible: !themeList.visible
        spacing: Commons.Style.space(6)

        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          text: root.updateService.themeRefreshing ? "\uf021" : "\uf1fc"
          color: root.updateService.themeError !== ""
            ? root.urgent : root.dim
          font.family: root.fontFamily
          font.pixelSize: Commons.Style.font.display
        }

        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          text: root.summaryText()
          color: root.dim
          font.family: root.fontFamily
          font.pixelSize: Commons.Style.font.bodySmall
        }
      }
    }

    Rectangle {
      Layout.fillWidth: true
      Layout.preferredHeight: 1
      color: root.panel.dividerColor
    }

    Row {
      objectName: "themeFooterActions"
      Layout.fillWidth: true
      Layout.preferredHeight: Commons.Style.space(28)
      spacing: Commons.Style.space(6)

      PanelButton {
        objectName: "themeFooterReapply"
        width: (parent.width - parent.spacing * 2) / 3
        visible: root.currentTheme !== null
        panel: root.panel
        text: root.updateService.currentThemeNeedsReapply
          ? "Re-Apply current" : "Re-Apply"
        selected: root.updateService.currentThemeNeedsReapply
        enabled: root.actionIdle
        controlHeight: Commons.Style.space(28)
        tooltipText: "Re-Apply the active user theme"
        onClicked: root.updateService.reapplyCurrentTheme()
      }

      PanelButton {
        objectName: "themeFooterCheck"
        width: root.currentTheme !== null
          ? (parent.width - parent.spacing * 2) / 3
          : (parent.width - parent.spacing) / 2
        panel: root.panel
        text: root.updateService.themeRefreshing ? "Checking…" : "Check themes"
        enabled: root.actionIdle
        controlHeight: Commons.Style.space(28)
        onClicked: root.updateService.refreshThemes()
      }

      PanelButton {
        objectName: "themeFooterUpdate"
        width: root.currentTheme !== null
          ? (parent.width - parent.spacing * 2) / 3
          : (parent.width - parent.spacing) / 2
        panel: root.panel
        text: root.updateService.themeRefreshing ? "Checking…"
          : Number(root.themeStatus.actionable || 0) > 0
            ? (Number(root.themeStatus.blocked || 0) > 0
                ? "Update clean (" : "Update all (")
              + root.themeStatus.actionable + ")"
            : Number(root.themeStatus.outdated || 0) > 0
              ? "Review first" : "No updates"
        iconText: "\uf019"
        primary: Number(root.themeStatus.actionable || 0) > 0
        enabled: root.actionIdle
          && Number(root.themeStatus.actionable || 0) > 0
        controlHeight: Commons.Style.space(28)
        onClicked: root.updateService.updateAllThemes()
      }
    }

    Text {
      Layout.fillWidth: true
      text: "Stock themes are maintained through package updates"
      color: root.dim
      font.family: root.fontFamily
      font.pixelSize: Commons.Style.font.caption
      elide: Text.ElideRight
    }
  }
}
