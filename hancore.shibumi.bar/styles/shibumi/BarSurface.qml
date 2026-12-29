pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Window
import qs.Commons as Commons
import "../../core" as Core
import "../../core/RunGeometry.js" as RunGeometry
import "../../core/ResponsiveLayout.js" as ResponsiveLayout
import "." as Shibumi

Item {
  id: root

  required property var bar
  property var layoutSession: null
  property string screenName: ""
  readonly property int responsiveStage: contentLoader.item
    && "narrowStage" in contentLoader.item
      ? Number(contentLoader.item.narrowStage) || 0 : 0
  readonly property var responsiveProbe: contentLoader.item
    && "responsiveProbe" in contentLoader.item
      ? contentLoader.item.responsiveProbe : ({})
  readonly property var reactorFacade: bar && bar.shell
    && typeof bar.shell.serviceFor === "function"
    ? bar.shell.serviceFor("hancore.shibumi.reactor") : null
  readonly property int reactorMode: reactorFacade
    ? Number(reactorFacade.mode || 0) : 0
  readonly property bool layoutProtected: bar.layoutController
    && "activeLayoutProtected" in bar.layoutController
    && bar.layoutController.activeLayoutProtected === true
  readonly property bool layoutChangesAllowed:
    layoutSession && layoutSession.editing || !layoutProtected
  focus: layoutSession && layoutSession.editing

  Loader {
    id: contentLoader
    anchors.fill: parent
    sourceComponent: horizontalContent
  }

  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.LeftButton
    z: -10

    onClicked: {
      if (root.layoutSession && root.layoutSession.editing)
        root.layoutSession.setEditing(false)
    }
    onDoubleClicked: {
      if (root.layoutSession) root.layoutSession.setEditing(true)
    }
  }

  Keys.onEscapePressed: {
    if (root.layoutSession) root.layoutSession.setEditing(false)
  }

  Connections {
    target: root.layoutSession

    function onEditingChanged() {
      if (root.layoutSession && root.layoutSession.editing)
        root.forceActiveFocus()
    }
  }

  Component {
    id: horizontalContent

    Item {
      id: horizontalSurface

      readonly property int frameInset: root.bar.visualTokens.islandInsetX
      readonly property int contentInset:
        root.bar.visualTokens.islandContentInsetX !== undefined
          ? root.bar.visualTokens.islandContentInsetX : Commons.Style.space(4)
      readonly property int cutPadding: Commons.Style.space(4)
      readonly property int centerGap: Commons.Style.space(12)
      readonly property string shellStyle: root.bar.visualTokens.shellStyle || "shibumi"
      readonly property bool shibumiShell: shellStyle === "shibumi"
      readonly property bool compactShell:
        ["fit", "dock", "notch"].indexOf(shellStyle) >= 0
      readonly property real naturalShellWidth:
        leftGroups.budgetWidthForStage(0) + leftExtras.width
        + centerGroups.budgetWidthForStage(0) + centerExtras.width
        + rightExtras.width + rightGroups.budgetWidthForStage(0)
        + leftGroups.editingWidthOverhead
        + centerGroups.editingWidthOverhead
        + rightGroups.editingWidthOverhead
        + 2 * centerGap + 2 * contentInset
        + (shellStyle === "notch"
          ? 2 * root.bar.visualTokens.shellWingWidth : 0)
      readonly property real shellWidth: shibumiShell
        ? Math.max(0, width - 2 * frameInset)
        : compactShell ? Math.min(width - 2 * frameInset,
            Math.max(Commons.Style.space(80), naturalShellWidth))
        : width
      // Fit/Dock/Notch are content-sized. Feeding their current shell width
      // back into responsive staging lets a transient provider width compact
      // the shell and hide G9/G10 even though the monitor still has room.
      // Stage against the output capacity; shellWidth remains presentation.
      readonly property real responsiveCapacity: compactShell
        ? Math.max(0, width - 2 * frameInset) : shellWidth
      readonly property real spacingRecovery: leftGroups.spacingRecovery
        + centerGroups.spacingRecovery + rightGroups.spacingRecovery
      readonly property real pixelRatio: root.Window.window
        ? root.Window.window.devicePixelRatio : 1
      // Fit has two rims. For one rim, move the ink (not the chrome) by
      // half its device width. Break half-pixel ties against glyph snapping.
      readonly property real inkOffset: {
        if (shibumiShell || shellStyle === "fit" || !root.bar.visualTokens.pillBorderWidth) return 0
        if (editing && shellStyle === "full" && plane.scale * (height + 2 / pixelRatio) > height) return 0
        const half = Math.round(pixelRatio) / 2
        const shift = root.bar.position === "bottom" ? half : -half
        return (Number.isInteger(pixelRatio) ? -Math.round(-shift) : Math.round(shift)) / pixelRatio
      }
      readonly property real expandedShellWidth: compactShell
        ? Math.min(width - 2 * frameInset, shellWidth + spacingRecovery) : shellWidth
      readonly property real expandedShellX: shibumiShell ? frameInset
        : compactShell ? Math.round((width - expandedShellWidth) * pixelRatio / 2) / pixelRatio
        : Math.round((width - expandedShellWidth) / 2)
      // Keep compact origins on the device grid; recover width, not outer padding.
      readonly property real shellX: compactShell && spacingRecovery > 0
        ? expandedShellX + Math.round((expandedShellWidth - shellWidth)
            * pixelRatio / 2) / pixelRatio
        : shibumiShell ? frameInset
        : compactShell ? Math.round((width - shellWidth) * pixelRatio / 2) / pixelRatio
        : Math.round((width - shellWidth) / 2)
      readonly property real shellContentInset: contentInset
        + (shellStyle === "notch"
          ? root.bar.visualTokens.shellWingWidth : 0)
      readonly property real contentWidth: Math.max(0, shellWidth - 2 * shellContentInset)
      readonly property real measuredCenterSpan: Math.max(0,
        rightRegion.x - (leftRegion.x + leftRegion.width) - 2 * centerGap)
      // Let the clock expand in edit mode without feeding back its virtual width.
      readonly property real centerAvailableWidth: editing ? responsiveCapacity
        : ResponsiveLayout.centerAvailableWidth(compactShell, width,
          frameInset, shellContentInset, leftRegion.width, rightRegion.width,
          centerGap, measuredCenterSpan, centerExtras.width)
      // Read by responsive decisions without advancing positioned geometry
      // or the legacy budget's notification/animation path.
      readonly property real currentCenterAvailableWidth: editing || compactShell
        ? centerAvailableWidth : Math.max(0,
          responsiveCapacity - 2 * shellContentInset
          - leftGroups.width - leftExtras.width
          - rightExtras.width - rightGroups.width - 2 * centerGap
          - centerExtras.width)
      readonly property bool editing: !!root.layoutSession?.editing
      readonly property int narrowStage: editing ? 0 : restStage
      property int restStage: 0
      property bool switching: false
      property bool icons: false
      onEditingChanged: {
        switching = true
        if (!editing && restStage) leftGroups.measuring = centerGroups.measuring = rightGroups.measuring = true
        if (!editing) icons = false
        scheduleNarrowUpdate()
      }
      readonly property real responsiveSideInset: shellContentInset
      readonly property var centerFloors: centerGroups.stageMinimumWidths.map(w => Math.max(80, w))
      readonly property var narrowCandidateWidths: {
        const left = leftGroups.stageBudgetWidths, right = rightGroups.stageBudgetWidths
        const center = centerFloors
        const fixed = 2 * centerGap + 2 * responsiveSideInset
          + leftExtras.width + centerExtras.width + rightExtras.width
        return ResponsiveLayout.Stages.map(i => (left[i] || 0) + (right[i] || 0)
          + (center[i] || 80) + fixed)
      }
      readonly property var responsiveProbe: ({
        shellWidth: Math.round(shellWidth),
        capacity: Math.round(responsiveCapacity),
        stage: narrowStage,
        candidates: narrowCandidateWidths.map(function(value) {
          return Math.round(Number(value) || 0)
        }),
        left: leftGroups.stageBudgetWidths,
        right: rightGroups.stageBudgetWidths,
        extras: [leftExtras.width, centerExtras.width, rightExtras.width],
        centerFloor: Math.round(centerFloors[narrowStage] || 80),
        centerAvailable: Math.round(centerAvailableWidth)
      })
      readonly property real idealCenterX: Math.round((width - centerRegion.width) / 2)
      readonly property real minCenterX: Math.round(leftRegion.x + leftRegion.width + centerGap)
      readonly property real maxCenterX: Math.round(rightRegion.x - centerGap - centerRegion.width)
      readonly property real logicalCenterTargetX: maxCenterX < minCenterX
        // At an exact fit, pixel rounding can make the two legal limits cross
        // by one pixel. Falling back to the screen center then overlaps the
        // asymmetric right run (notably G8 with G9/MPRIS). Split the tiny
        // deficit between both sides instead and preserve the visible gaps.
        ? Math.round((minCenterX + maxCenterX) / 2)
        : Math.max(minCenterX, Math.min(idealCenterX, maxCenterX))
      readonly property real expandedCenterTargetX: {
        const centerWidth = centerRegion.width + centerGroups.spacingRecovery
        const ideal = Math.round((width - centerWidth) / 2)
        const minimum = Math.round(expandedShellX + shellContentInset
          + leftRegion.width + leftGroups.spacingRecovery + centerGap)
        const maximum = Math.round(width - expandedShellX - shellContentInset
          - rightRegion.width - rightGroups.spacingRecovery - centerGap - centerWidth)
        return maximum < minimum ? Math.round((minimum + maximum) / 2)
          : Math.max(minimum, Math.min(ideal, maximum))
      }
      // Fractional ink widths need not add up to whole logical pixels. At
      // natural size share the rounding remainder between the two gaps.
      readonly property real centerTargetX: plane.overflow > 0
        ? leftRegion.x + leftRegion.width + centerGap
        : compactShell && root.bar.visualTokens.inkSpacing
          && shellWidth === naturalShellWidth
        ? (leftRegion.x + leftRegion.width + rightRegion.x - centerRegion.width) / 2
        : (shibumiShell || compactShell) && spacingRecovery > 0
        ? expandedCenterTargetX + Math.round((logicalCenterTargetX
            - expandedCenterTargetX) * pixelRatio) / pixelRatio
        : logicalCenterTargetX
      readonly property var runs: {
        void(leftGroups.groupGeometry)
        void(centerGroups.groupGeometry)
        void(rightGroups.groupGeometry)
        void(leftRegion.x)
        void(leftRegion.width)
        void(centerRegion.x)
        void(centerRegion.width)
        void(rightRegion.x)
        void(rightRegion.width)
        void(runChrome.width)
        void(root.bar.layoutController.splits)
        const virtualRuns = RunGeometry.compute({
          width: runChrome.width + plane.overflow,
          padding: cutPadding,
          sections: [
            {
              x: leftRegion.x + leftGroups.x - runChrome.x,
              groups: leftGroups.groupGeometry,
              splits: root.bar.layoutController.splits.left
            },
            {
              x: centerRegion.x + centerGroups.x - runChrome.x,
              groups: centerGroups.groupGeometry,
              splits: root.bar.layoutController.splits.center
            },
            {
              x: rightRegion.x + rightGroups.x - runChrome.x,
              groups: rightGroups.groupGeometry,
              splits: root.bar.layoutController.splits.right
            }
          ],
          left: leftRegion.width > 0.5 ? {
            x: leftRegion.x - runChrome.x,
            width: leftRegion.width
          } : null,
          center: {
            x: centerRegion.x - runChrome.x,
            width: centerRegion.width
          },
          right: rightRegion.width > 0.5 ? {
            x: rightRegion.x - runChrome.x,
            width: rightRegion.width
          } : null,
          boundaries: root.bar.layoutController.splits.boundaries
        })
        if (!plane.overflow) return virtualRuns
        // Project cuts back onto full-height chrome, retaining both outer rims.
        const inset = shellContentInset * (1 - plane.scale)
        return virtualRuns.map((run, i) => ({
          x: i ? inset + run.x * plane.scale : 0,
          width: run.width * plane.scale + (i ? 0 : inset)
            + (i === virtualRuns.length - 1 ? inset : 0)
        }))
      }

      function toggleBoundary(index) {
        if (!root.layoutChangesAllowed) return false
        return root.bar.layoutController.toggleSplit(
          "boundaries", index,
          root.layoutSession && root.layoutSession.editing)
      }

      function updateNarrowStage() {
        if (editing) return
        restStage = ResponsiveLayout.nextNarrowStage(leftGroups.measuring ? 0 : restStage,
          responsiveCapacity, narrowCandidateWidths)
        leftGroups.measuring = centerGroups.measuring = rightGroups.measuring = false
      }

      function scheduleNarrowUpdate() { narrowTimer.restart() }

      function resetResponsiveProbe() {
        // Discard hysteresis after transient provider swaps. Give hidden
        // providers a polish cycle to refresh their natural widths, without
        // ever admitting them to the positioned layout for measurement.
        if (editing) return
        if (!restStage) return updateNarrowStage()
        leftGroups.measuring = centerGroups.measuring = rightGroups.measuring = true
        scheduleNarrowUpdate()
      }

      onWidthChanged: scheduleNarrowUpdate()
      onNarrowCandidateWidthsChanged: scheduleNarrowUpdate()
      Component.onCompleted: scheduleNarrowUpdate()

      Timer {
        id: narrowTimer
        interval: 80
        onTriggered: {
          horizontalSurface.updateNarrowStage()
          horizontalSurface.switching = false
        }
      }

      Timer {
        id: responsiveResetTimer
        interval: 220
        onTriggered: horizontalSurface.resetResponsiveProbe()
      }

      Connections {
        target: root.bar && root.bar.shell
          && typeof root.bar.shell.serviceFor === "function"
          ? root.bar.shell.serviceFor("hancore.shibumi.state") : null
        ignoreUnknownSignals: true
        function onRevisionChanged() { responsiveResetTimer.restart() }
      }

      Connections {
        target: root.bar
        ignoreUnknownSignals: true
        function onLayoutConfigChanged() { responsiveResetTimer.restart() }
      }

      Shibumi.RunChrome {
        id: runChrome

        bar: root.bar
        screenName: root.screenName
        screenX: horizontalSurface.shellX
        runs: horizontalSurface.runs
        visible: !root.bar.signPalette
        x: horizontalSurface.shellX
        width: Math.max(0, horizontalSurface.shellWidth)
        height: horizontalSurface.shibumiShell
          ? Math.min(parent.height, root.bar.visualTokens.islandHeight)
          : parent.height
        y: horizontalSurface.shibumiShell
          ? (root.bar.position === "bottom" ? 0
            : root.bar.visualTokens.islandOffsetY)
          : (root.bar.position === "bottom"
            ? parent.height - height : 0)
        z: 0
      }

      Rectangle {
        objectName: "shibumi-editing-frame"
        x: runChrome.x - Commons.Style.space(3)
        y: root.bar.layoutController.v2Mode
          ? runChrome.y - Commons.Style.space(3) : border.width
        width: runChrome.width + Commons.Style.space(6)
        height: root.bar.layoutController.v2Mode
          ? runChrome.height + Commons.Style.space(6)
          : Math.max(0, parent.height - 2 * border.width)
        visible: root.layoutSession && root.layoutSession.editing
        color: "transparent"
        border.width: 1
        border.color: root.bar.signPalette?.ink ?? root.bar.urgent
        radius: root.bar.layoutController.v2Mode
          ? 0 : root.bar.visualTokens.islandRadius + Commons.Style.space(2)
        z: 80

        SequentialAnimation on opacity {
          running: root.layoutSession && root.layoutSession.editing
          loops: Animation.Infinite
          OpacityAnimator {
            from: 1
            to: 0.45
            duration: 900
            easing.type: Easing.InOutSine
          }
          OpacityAnimator {
            from: 0.45
            to: 1
            duration: 900
            easing.type: Easing.InOutSine
          }
        }
      }

      Loader {
        id: gapEffectsLoader

        active: !root.bar.barHidden
          && root.bar.layoutController.v2Mode !== true
          && !root.layoutSession?.editing
          && root.reactorMode >= 1 && root.reactorMode <= 10
          && horizontalSurface.runs.length > 1
        x: runChrome.x
        y: runChrome.y
        width: runChrome.width
        height: runChrome.height
        z: 5
        sourceComponent: !active ? null
          : root.reactorMode === 7 || root.reactorMode === 8 ? reactorEventComponent
          : gapEffectsComponent

        Component {
          id: gapEffectsComponent

          Core.GapLight {
            tokens: root.bar.signPalette ?? root.bar.visualTokens
            mode: root.reactorMode
            islands: horizontalSurface.runs.map(r => ({start:r.x, end:r.x+r.width}))
            cutting: !!root.bar.tooltipTarget?.cutting
          }
        }

        Component {
          id: reactorEventComponent

          Shibumi.ReactorEventLayer {
            bar: root.bar
            service: root.reactorFacade
            runs: horizontalSurface.runs
            screenName: root.screenName
          }
        }
      }

      // One transform for all three rows and their divider hit areas. Include
      // actual placeholders, add buttons and extras, not just widget budgets.
      Item {
        id: plane
        readonly property real needed: horizontalSurface.editing ? leftGroups.width + leftExtras.width
          + centerGroups.width + centerExtras.width + rightGroups.width + rightExtras.width + 2 * horizontalSurface.centerGap : 0
        readonly property real overflow: Math.max(0, needed - horizontalSurface.contentWidth)
        // Decide outside the width binding, against the output (not Fit's
        // current chrome). Latch until exit even if a drag frees space.
        readonly property bool crowded: horizontalSurface.editing && !horizontalSurface.icons
          && needed + 2 * horizontalSurface.shellContentInset > horizontalSurface.responsiveCapacity + .01
        Connections {
          target: root.layoutSession
          ignoreUnknownSignals: true
          function onEditingStarted() { plane.compact() }
        }
        onCrowdedChanged: if (crowded) Qt.callLater(compact)
        function compact() { if (crowded) horizontalSurface.icons = true }
        width: parent.width + overflow
        height: runChrome.height
        y: runChrome.y
        z: 10
        transformOrigin: Item.Left
        scale: overflow ? horizontalSurface.contentWidth / (horizontalSurface.contentWidth + overflow) : 1
        x: leftRegion.x * (1 - scale)
      }

      // Keep the positioned batch root outside the temporary row layer:
      // otherwise Qt merges the rows on exit and reuploads unrelated glyphs.
      component RegionRow: Item {
        parent: plane
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: horizontalSurface.inkOffset
        default property alias entries: row.data
        implicitWidth: row.width
        implicitHeight: row.height
        data: Row {
          id: row
          layer.enabled: horizontalSurface.icons || plane.overflow > 0
          layer.smooth: true
          layer.sourceRect: Qt.rect(-2, -2, width + 4, height + 4)
        }
      }

      RegionRow {
        id: leftRegion

        anchors.left: parent.left
        anchors.leftMargin: horizontalSurface.shellX
          + horizontalSurface.shellContentInset

        Shibumi.GroupSection {
          id: leftGroups
          editIcons: horizontalSurface.icons
          // Provider-owned extras may follow the full bar height while the
          // grouped V1 row remains 32px. Center both siblings independently
          // so either height cannot displace the other from the island axis.
          anchors.verticalCenter: parent.verticalCenter
          bar: root.bar
          region: "left"
          screenName: root.screenName
          layoutSession: root.layoutSession
          visibilityStage: horizontalSurface.narrowStage
        }

        Core.BarSection {
          id: leftExtras
          anchors.verticalCenter: parent.verticalCenter
          bar: root.bar
          region: "left-extra"
          screenName: root.screenName
          entries: root.bar.unassignedLayoutEntries("left")
        }
      }

      RegionRow {
        id: centerRegion
        x: horizontalSurface.centerTargetX

        Behavior on x {
          enabled: !horizontalSurface.editing && !horizontalSurface.switching
          NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
        }

        Shibumi.GroupSection {
          id: centerGroups
          editIcons: horizontalSurface.icons
          anchors.verticalCenter: parent.verticalCenter
          bar: root.bar
          region: "center"
          screenName: root.screenName
          layoutSession: root.layoutSession
          visibilityStage: horizontalSurface.narrowStage
          // The widget API uses zero for an unconstrained width.
          availableWidth: Math.max(1, horizontalSurface.centerAvailableWidth)
          restageAvailableWidth: Math.max(1, horizontalSurface.currentCenterAvailableWidth)
          layoutBusy: leftGroups.savingsPending || centerGroups.savingsPending
            || rightGroups.savingsPending
        }

        Core.BarSection {
          id: centerExtras
          anchors.verticalCenter: parent.verticalCenter
          bar: root.bar
          region: "center-extra"
          screenName: root.screenName
          entries: root.bar.unassignedLayoutEntries("center")
        }
      }

      RegionRow {
        id: rightRegion

        anchors.right: parent.right
        anchors.rightMargin: horizontalSurface.shellX
          + horizontalSurface.shellContentInset

        Core.BarSection {
          id: rightExtras
          anchors.verticalCenter: parent.verticalCenter
          bar: root.bar
          region: "right-extra"
          screenName: root.screenName
          entries: root.bar.unassignedLayoutEntries("right")
        }

        Shibumi.GroupSection {
          id: rightGroups
          editIcons: horizontalSurface.icons
          anchors.verticalCenter: parent.verticalCenter
          bar: root.bar
          region: "right"
          screenName: root.screenName
          layoutSession: root.layoutSession
          visibilityStage: horizontalSurface.narrowStage
        }
      }

      component BoundaryMarker: Item {
        id: boundaryMarker
        parent: plane

        property real boundaryX: 0
        property int boundaryIndex: -1
        readonly property bool splitOn: boundaryIndex >= 0
          && root.bar.layoutController.splitEnabled("boundaries", boundaryIndex)

        visible: boundaryX > 0 && boundaryIndex >= 0
        x: boundaryX - width / 2
        width: 14
        height: horizontalSurface.height
        y: -plane.y
        z: 40

        Rectangle {
          anchors.centerIn: parent
          width: 1
          height: Math.min(parent.height - 8, 14)
          visible: boundaryMarker.splitOn
            && !horizontalSurface.shibumiShell
          color: root.bar.signPalette ? (boundaryMouse.containsMouse ? root.bar.signPalette.ink : root.bar.signPalette.separator)
            : boundaryMouse.containsMouse ? root.bar.urgent
            : root.bar.visualTokens.separator !== undefined
              ? root.bar.visualTokens.separator : root.bar.visualTokens.sumi
          opacity: 0.62

          Behavior on color { enabled: root.bar.foregroundAnimationEnabled; ColorAnimation { duration: 120 } }
        }

        Text {
          anchors.centerIn: parent
          visible: root.bar.layoutController.v2Mode === true && !boundaryMarker.splitOn
          text: "•"
          color: root.bar.signPalette?.ink ?? (boundaryMouse.containsMouse ? root.bar.urgent : root.bar.visualTokens.sumi)
          font.pixelSize: 10
          font.family: root.bar.fontFamily
          opacity: root.layoutSession && root.layoutSession.editing
            ? boundaryMouse.containsMouse ? 0.95 : 0.34
            : boundaryMouse.containsMouse ? 0.9 : 0

          Behavior on opacity { NumberAnimation { duration: 120 } }
        }

        Shibumi.CutTarget {
          id: boundaryMouse
          bar: root.bar
          split: boundaryMarker.splitOn
          anchors.fill: parent
          enabled: root.layoutChangesAllowed
          hoverEnabled: true
          acceptedButtons: Qt.LeftButton
          cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
          onClicked: horizontalSurface.toggleBoundary(boundaryMarker.boundaryIndex)
        }
      }

      BoundaryMarker {
        boundaryIndex: 0
        boundaryX: leftRegion.width > 0.5 && centerRegion.width > 0.5
          ? leftRegion.x + leftRegion.width + Commons.Style.space(9) : 0
      }

      BoundaryMarker {
        boundaryIndex: 1
        boundaryX: centerRegion.width > 0.5 && rightRegion.width > 0.5
          ? rightRegion.x - Commons.Style.space(9) : 0
      }
    }
  }
}
