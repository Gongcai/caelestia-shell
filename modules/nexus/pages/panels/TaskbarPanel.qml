pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    readonly property list<PositionOption> positionItems: [
        PositionOption {
            value: "left"
            text: qsTr("Left")
            icon: "dock_to_left"
        },
        PositionOption {
            value: "right"
            text: qsTr("Right")
            icon: "dock_to_right"
        }
    ]
    readonly property bool editingGlobalBar: nState.selectedBarScreen === "*"
    readonly property string targetBarScreen: nState.selectedBarScreen || "*"
    readonly property var targetBarConfig: editingGlobalBar ? GlobalConfig.bar : GlobalConfig.forScreen(targetBarScreen).bar

    function resetBarOverride(): void {
        if (editingGlobalBar)
            return;
        const config = GlobalConfig.forScreen(targetBarScreen);
        config.bar.resetOption("position");
        config.save();
    }

    title: qsTr("Taskbar")
    isSubPage: true

    Component.onCompleted: {
        if (!nState.selectedBarScreen)
            nState.selectedBarScreen = "*";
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
                type: root.editingGlobalBar ? IconTextButton.Filled : IconTextButton.Tonal
                onClicked: root.nState.selectedBarScreen = "*"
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
                    type: modelData.name === root.targetBarScreen ? IconTextButton.Filled : IconTextButton.Tonal
                    onClicked: root.nState.selectedBarScreen = modelData.name
                }
            }
        }

        IconTextButton {
            Layout.alignment: Qt.AlignHCenter
            Layout.bottomMargin: Tokens.padding.small
            visible: !root.editingGlobalBar
            icon: "language"
            text: qsTr("Use global taskbar position")
            font: Tokens.font.label.large
            isRound: true
            shapeMorph: true
            type: IconTextButton.Text
            onClicked: root.resetBarOverride()
        }

        // Behaviour
        SectionHeader {
            text: qsTr("Behaviour")
        }

        SelectRow {
            first: true
            label: qsTr("Position")
            subtext: qsTr("Choose which side of the screen holds the taskbar")
            menuItems: root.positionItems
            active: root.positionItems.find(item => item.value === root.targetBarConfig.position) ?? root.positionItems[0]
            onSelected: item => root.targetBarConfig.position = (item as PositionOption).value
        }

        ToggleRow {
            text: qsTr("Persistent")
            subtext: qsTr("Keep the bar visible at all times")
            checked: Config.bar.persistent
            onToggled: GlobalConfig.bar.persistent = checked
        }

        ToggleRow {
            text: qsTr("Show on hover")
            subtext: qsTr("Reveal the bar when the cursor reaches the screen edge")
            checked: Config.bar.showOnHover
            onToggled: GlobalConfig.bar.showOnHover = checked
        }

        StepperRow {
            last: true
            label: qsTr("Drag threshold")
            subtext: qsTr("Pixels dragged before the bar reveals")
            value: Config.bar.dragThreshold
            from: 0
            to: 200
            stepSize: 5
            onMoved: v => GlobalConfig.bar.dragThreshold = v
        }

        // Components
        SectionHeader {
            text: qsTr("Components")
        }

        NavRow {
            first: true
            icon: "workspaces"
            text: qsTr("Workspaces")
            subtext: qsTr("Indicators, window icons")
            onClicked: root.nState.openSubPage(6)
        }

        NavRow {
            icon: "web_asset"
            text: qsTr("Active window")
            subtext: qsTr("Title display, popout")
            onClicked: root.nState.openSubPage(7)
        }

        NavRow {
            icon: "widgets"
            text: qsTr("Tray")
            subtext: qsTr("System tray icons")
            onClicked: root.nState.openSubPage(8)
        }

        NavRow {
            icon: "signal_cellular_alt"
            text: qsTr("Status icons")
            subtext: qsTr("Visible indicators")
            onClicked: root.nState.openSubPage(9)
        }

        NavRow {
            last: true
            icon: "schedule"
            text: qsTr("Clock")
            subtext: qsTr("Date, icon, background")
            onClicked: root.nState.openSubPage(10)
        }

        // Scroll actions
        SectionHeader {
            text: qsTr("Scroll actions")
        }

        ToggleRow {
            first: true
            text: qsTr("Workspaces")
            subtext: qsTr("Scroll over the workspace indicator to switch workspaces")
            checked: Config.bar.scrollActions.workspaces
            onToggled: GlobalConfig.bar.scrollActions.workspaces = checked
        }

        ToggleRow {
            text: qsTr("Volume")
            subtext: qsTr("Scroll on the top half of the bar to adjust volume")
            checked: Config.bar.scrollActions.volume
            onToggled: GlobalConfig.bar.scrollActions.volume = checked
        }

        ToggleRow {
            last: true
            text: qsTr("Brightness")
            subtext: qsTr("Scroll on the bottom half of the bar to adjust brightness")
            checked: Config.bar.scrollActions.brightness
            onToggled: GlobalConfig.bar.scrollActions.brightness = checked
        }
    }

    component PositionOption: MenuItem {
        required property string value
    }
}
