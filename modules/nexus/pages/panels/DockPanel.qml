pragma ComponentBehavior: Bound

// Dock settings adapted from Serpantinum; modified for Caelestia Shell on 2026-10-18.
// Copyright (C) 2026 Illia Miroshnichenko. Licensed under AGPL-3.0-or-later;
// see third_party/serpantinum/NOTICE.md.

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.modules.nexus.common
import qs.services

PageBase {
    id: root

    readonly property bool editingGlobalDock: nState.selectedDockScreen === "*"
    readonly property string targetDockScreen: nState.selectedDockScreen || "*"
    readonly property var targetDockConfig: editingGlobalDock ? GlobalConfig.dock : GlobalConfig.forScreen(targetDockScreen).dock
    readonly property list<MenuItem> positionItems: [
        PositionOption { value: "left"; text: qsTr("Left"); icon: "dock_to_left" },
        PositionOption { value: "right"; text: qsTr("Right"); icon: "dock_to_right" },
        PositionOption { value: "top"; text: qsTr("Top"); icon: "vertical_align_top" },
        PositionOption { value: "bottom"; text: qsTr("Bottom"); icon: "dock_to_bottom" }
    ]
    readonly property list<MenuItem> scopeItems: [
        ScopeOption { value: "auto"; text: qsTr("Automatic") },
        ScopeOption { value: "all"; text: qsTr("All displays and workspaces") },
        ScopeOption { value: "output"; text: qsTr("This display") },
        ScopeOption { value: "workspace"; text: qsTr("This workspace") }
    ]

    title: qsTr("Dock")
    isSubPage: true

    Component.onCompleted: {
        if (!nState.selectedDockScreen)
            nState.selectedDockScreen = "*";
    }

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        SectionHeader {
            first: true
            text: qsTr("Target display")
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.bottomMargin: Tokens.padding.small
            spacing: Tokens.spacing.small

            IconTextButton {
                Layout.fillWidth: true
                icon: "all_inclusive"
                text: qsTr("All displays")
                font: Tokens.font.body.small
                isRound: true
                shapeMorph: true
                type: root.editingGlobalDock ? IconTextButton.Filled : IconTextButton.Tonal
                onClicked: root.nState.selectedDockScreen = "*"
            }

            Repeater {
                model: Screens.screens

                IconTextButton {
                    required property ShellScreen modelData

                    Layout.fillWidth: true
                    icon: "monitor"
                    text: modelData.name
                    font: Tokens.font.body.small
                    isRound: true
                    shapeMorph: true
                    type: modelData.name === root.targetDockScreen ? IconTextButton.Filled : IconTextButton.Tonal
                    onClicked: root.nState.selectedDockScreen = modelData.name
                }
            }
        }

        IconTextButton {
            Layout.alignment: Qt.AlignHCenter
            Layout.bottomMargin: Tokens.padding.small
            visible: !root.editingGlobalDock
            icon: "language"
            text: qsTr("Use global dock settings")
            font: Tokens.font.label.large
            isRound: true
            shapeMorph: true
            type: IconTextButton.Text
            onClicked: {
                const config = GlobalConfig.forScreen(root.targetDockScreen);
                for (const key of ["enabled", "position", "onTop", "elementSize", "floating", "background", "exclusive", "autohide", "smartAutohide", "autohideTimeout", "overrideBoundsCorrection", "enableScrolling", "visibleElements", "hoverScale", "cascadeScale", "focusRunning", "showRunningIndicators", "showRunningApps", "runningScope", "apps"]) {
                    config.dock.resetOption(key);
                }
            }
        }

        SectionHeader {
            text: qsTr("General")
        }

        ToggleRow {
            first: true
            text: qsTr("Enabled")
            subtext: qsTr("Show the application dock on this display")
            checked: root.targetDockConfig.enabled
            onToggled: root.targetDockConfig.enabled = checked
        }

        SelectRow {
            label: qsTr("Position")
            subtext: qsTr("Choose the screen edge for the dock")
            menuItems: root.positionItems
            active: root.positionItems.find(item => item.value === root.targetDockConfig.position) ?? root.positionItems[3]
            onSelected: item => root.targetDockConfig.position = (item as PositionOption).value
        }

        ToggleRow {
            text: qsTr("Place above windows")
            subtext: qsTr("Keep the dock in front of regular application windows")
            checked: root.targetDockConfig.onTop
            onToggled: root.targetDockConfig.onTop = checked
        }

        ToggleRow {
            text: qsTr("Floating")
            subtext: qsTr("Leave a gap between the dock and the screen edge")
            checked: root.targetDockConfig.floating
            onToggled: root.targetDockConfig.floating = checked
        }

        ToggleRow {
            text: qsTr("Background")
            subtext: qsTr("Draw a styled surface behind dock icons")
            checked: root.targetDockConfig.background
            onToggled: root.targetDockConfig.background = checked
        }

        ToggleRow {
            last: true
            text: qsTr("Reserve screen space")
            subtext: qsTr("Keep maximized windows clear of the dock")
            checked: root.targetDockConfig.exclusive
            onToggled: root.targetDockConfig.exclusive = checked
        }

        SectionHeader {
            text: qsTr("Applications")
        }

        StyledText {
            Layout.fillWidth: true
            Layout.bottomMargin: Tokens.padding.small
            text: qsTr("Launchpad stays pinned first and opens Caelestia's built-in app grid.")
            color: Colours.palette.m3outline
            font: Tokens.font.label.small
            wrapMode: Text.WordWrap
        }

        ListEditor {
            function labelFor(item: var): string {
                return item.name || item.id;
            }

            first: true
            values: root.targetDockConfig.apps.values
            onItemMoved: (from, to) => root.targetDockConfig.apps.move(from, to)
            onItemRemoved: index => root.targetDockConfig.apps.remove(index)
        }

        DialogSelectButton {
            id: appPicker

            function keyFor(item: var): string { return item.id; }
            function labelFor(item: var): string { return item.name; }

            rootParent: root.flickable
            icon: "add"
            label: qsTr("Add application")
            header: qsTr("Choose an application")
            acceptLabel: qsTr("Add")
            searchable: true
            model: [...DesktopEntries.applications.values]
                .filter(entry => !root.targetDockConfig.apps.values.some(app => app.id === entry.id))
                .sort((a, b) => a.name.localeCompare(b.name))

            onAccepted: {
                if (!selectedItem)
                    return;
                const entry = DesktopEntries.byId(selectedItem);
                if (!entry)
                    return;
                root.targetDockConfig.apps.insert({
                    id: entry.id,
                    name: entry.name,
                    comment: entry.comment || "",
                    icon: entry.icon || ""
                });
            }
        }

        SectionHeader {
            text: qsTr("Display")
        }

        StepperRow {
            first: true
            label: qsTr("Icon size")
            value: root.targetDockConfig.elementSize
            from: 28
            to: 88
            stepSize: 2
            onMoved: value => root.targetDockConfig.elementSize = value
        }

        ToggleRow {
            text: qsTr("Correct size for screen edges")
            subtext: qsTr("Reduce the dock size when it would extend beyond the display")
            checked: !root.targetDockConfig.overrideBoundsCorrection
            onToggled: root.targetDockConfig.overrideBoundsCorrection = !checked
        }

        ToggleRow {
            text: qsTr("Scroll through icons")
            subtext: qsTr("Use the mouse wheel when the dock has more icons than fit")
            checked: root.targetDockConfig.enableScrolling
            onToggled: root.targetDockConfig.enableScrolling = checked
        }

        StepperRow {
            last: true
            label: qsTr("Visible icons")
            value: root.targetDockConfig.visibleElements
            from: 3
            to: 20
            stepSize: 1
            enabled: root.targetDockConfig.enableScrolling
            onMoved: value => root.targetDockConfig.visibleElements = value
        }

        SectionHeader {
            text: qsTr("Interaction")
        }

        StepperRow {
            first: true
            label: qsTr("Hover magnification")
            subtext: qsTr("Scale icons while the pointer is over the dock")
            value: root.targetDockConfig.hoverScale
            from: 100
            to: 160
            stepSize: 5
            onMoved: value => root.targetDockConfig.hoverScale = value
        }

        ToggleRow {
            text: qsTr("Fish-eye spread")
            subtext: qsTr("Magnify and push nearby icons more strongly")
            checked: root.targetDockConfig.cascadeScale
            onToggled: root.targetDockConfig.cascadeScale = checked
        }

        ToggleRow {
            text: qsTr("Auto-hide")
            subtext: qsTr("Hide the dock after the pointer leaves")
            checked: root.targetDockConfig.autohide
            onToggled: root.targetDockConfig.autohide = checked
        }

        StepperRow {
            label: qsTr("Hide delay")
            value: root.targetDockConfig.autohideTimeout
            from: 0
            to: 5000
            stepSize: 100
            enabled: root.targetDockConfig.autohide || root.targetDockConfig.smartAutohide
            onMoved: value => root.targetDockConfig.autohideTimeout = value
        }

        ToggleRow {
            last: true
            text: qsTr("Smart auto-hide")
            subtext: qsTr("Auto-hide only while the active workspace has windows")
            checked: root.targetDockConfig.smartAutohide
            onToggled: root.targetDockConfig.smartAutohide = checked
        }

        SectionHeader {
            text: qsTr("Running applications")
        }

        ToggleRow {
            first: true
            text: qsTr("Focus open windows")
            subtext: qsTr("Click a pinned app to switch to its open window")
            checked: root.targetDockConfig.focusRunning
            onToggled: root.targetDockConfig.focusRunning = checked
        }

        ToggleRow {
            text: qsTr("Running indicators")
            subtext: qsTr("Mark pinned applications that have open windows")
            checked: root.targetDockConfig.showRunningIndicators
            onToggled: root.targetDockConfig.showRunningIndicators = checked
        }

        ToggleRow {
            text: qsTr("Show unpinned running apps")
            subtext: qsTr("Add open applications that are not in the pinned list")
            checked: root.targetDockConfig.showRunningApps
            onToggled: root.targetDockConfig.showRunningApps = checked
        }

        SelectRow {
            last: true
            label: qsTr("Running app scope")
            menuItems: root.scopeItems
            active: root.scopeItems.find(item => item.value === root.targetDockConfig.runningScope) ?? root.scopeItems[0]
            onSelected: item => root.targetDockConfig.runningScope = (item as ScopeOption).value
        }
    }

    component PositionOption: MenuItem {
        required property string value
    }

    component ScopeOption: MenuItem {
        required property string value
    }
}
