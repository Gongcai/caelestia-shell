// Adapted from Serpantinum's dock; modified for Caelestia Shell on 2026-10-18.
// Copyright (C) 2026 Illia Miroshnichenko. Licensed under AGPL-3.0-or-later;
// see third_party/serpantinum/NOTICE.md.

import QtQuick
import Quickshell
import Quickshell.Widgets
import Caelestia.Config
import qs.components
import qs.services

Item {
    id: root

    required property var dock
    required property var item
    required property int modelIndex

    readonly property real magnification: Math.max(1, dock.dockConfig.hoverScale / 100)
    readonly property bool separator: !!item.separator
    readonly property real centerPosition: dock.itemCenterAt(modelIndex)
    readonly property real fisheyeRadius: dock.dockConfig.cascadeScale ? 1.25 : 0.9
    readonly property real hoverAmount: !separator && dock.hoverPosition >= 0
        ? Math.exp(-0.5 * Math.pow((centerPosition - dock.hoverPosition) / Math.max(1, dock.iconSize + dock.gap) / fisheyeRadius, 2))
        : 0
    readonly property real scaleFactor: 1 + (magnification - 1) * hoverAmount
    readonly property real spread: Math.min(dock.gap + 2, dock.iconSize * (scaleFactor - 1) * 0.75)
    readonly property real pointerDelta: (centerPosition - dock.hoverPosition) / Math.max(1, dock.iconSize + dock.gap)
    readonly property real lift: Math.max(0, Math.min(1, (scaleFactor - 1) / Math.max(0.01, magnification - 1))) * dock.fishEyeLift
    readonly property real targetOffsetX: dock.vertical
        ? (dock.dockConfig.position === "left" ? lift : -lift)
        : spread * Math.tanh(pointerDelta * 1.5)
    readonly property real targetOffsetY: dock.vertical
        ? spread * Math.tanh(pointerDelta * 1.5)
        : (dock.dockConfig.position === "top" ? lift : -lift)
    property real currentOffsetX: targetOffsetX
    property real currentOffsetY: targetOffsetY

    width: dock.vertical ? dock.iconSize : separator ? 1 : dock.iconSize
    height: dock.vertical ? separator ? 1 : dock.iconSize : dock.iconSize
    z: separator ? 0 : Math.round(scaleFactor * 100)

    Behavior on currentOffsetX {
        NumberAnimation { duration: 110; easing.type: Easing.OutCubic }
    }
    Behavior on currentOffsetY {
        NumberAnimation { duration: 110; easing.type: Easing.OutCubic }
    }

    transform: Translate {
        x: root.currentOffsetX
        y: root.currentOffsetY
    }

    StyledRect {
        id: tile

        anchors.centerIn: parent
        width: parent.width
        height: parent.height
        radius: dock.contentItem.Tokens.rounding.large
        color: stateLayer.containsMouse ? Qt.alpha(Colours.palette.m3onSurface, 0.09) : "transparent"
        scale: root.scaleFactor
        transformOrigin: Item.Center
        visible: !root.separator

        Behavior on scale {
            NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
        }

        StateLayer {
            id: stateLayer
            radius: tile.radius
            onClicked: event => root.dock.activate(root.item, event.modifiers)
        }

        IconImage {
            anchors.fill: parent
            anchors.margins: Math.max(4, root.dock.iconSize * 0.12)
            asynchronous: true
            source: String(root.item.icon || "").startsWith("file://") ? root.item.icon : Quickshell.iconPath(root.item.icon || "", "image-missing")
        }

        MaterialIcon {
            anchors.centerIn: parent
            visible: !root.item.icon
            text: "apps"
            color: Colours.palette.m3onSurface
            fontStyle: dock.contentItem.Tokens.font.icon.large
        }
    }

    Rectangle {
        visible: root.separator
        anchors.centerIn: parent
        width: dock.vertical ? Math.round(dock.iconSize * 0.52) : 1
        height: dock.vertical ? 1 : Math.round(dock.iconSize * 0.52)
        radius: dock.contentItem.Tokens.rounding.full
        color: Qt.alpha(Colours.palette.m3outlineVariant, 0.8)
    }

    Rectangle {
        visible: !root.separator && dock.dockConfig.showRunningIndicators && !item.launchpad && dock.windowsFor(item, false).length > 0
        width: dock.vertical ? 4 : 16
        height: dock.vertical ? 16 : 4
        radius: dock.contentItem.Tokens.rounding.full
        color: Colours.palette.m3primary
        x: dock.vertical ? (dock.dockConfig.position === "left" ? 0 : parent.width - width) : (parent.width - width) / 2
        y: dock.vertical ? (parent.height - height) / 2 : (dock.dockConfig.position === "top" ? 0 : parent.height - height)
    }

}
