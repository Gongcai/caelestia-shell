import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.controls

Item {
    id: root

    required property ScreenState screenState

    implicitWidth: controls.implicitWidth
    implicitHeight: controls.implicitHeight

    Connections {
        function onDashboardChanged(): void {
            if (!root.screenState.dashboard)
                bookMenu.expanded = false;
        }

        function onDashboardTabChanged(): void {
            bookMenu.expanded = false;
        }

        function onDashboardLyricsWordModeChanged(): void {
            if (!root.screenState.dashboardLyricsWordMode)
                bookMenu.expanded = false;
        }

        target: root.screenState
    }

    RowLayout {
        id: controls

        anchors.left: parent.left
        anchors.top: parent.top
        spacing: Tokens.spacing.extraSmall

        IconButton {
            type: IconButton.Text
            isToggle: true
            isRound: true
            checked: root.screenState.dashboardLyricsWordMode
            icon: root.screenState.dashboardLyricsWordMode ? "menu_book" : "translate"
            ToolTip.visible: hovered
            ToolTip.text: checked ? qsTr("Switch to lyrics mode") : qsTr("Switch to word mode")
            onClicked: root.screenState.dashboardLyricsWordMode = internalChecked
        }

        IconButton {
            id: wordbookButton

            visible: root.screenState.dashboardLyricsWordMode
            type: IconButton.Text
            isRound: true
            icon: "library_books"
            ToolTip.visible: hovered
            ToolTip.text: qsTr("Select wordbook")
            onClicked: bookMenu.expanded = !bookMenu.expanded
        }

        IconButton {
            type: IconButton.Text
            isToggle: true
            isRound: true
            checked: root.screenState.dashboardLyrics
            icon: "view_sidebar"
            ToolTip.visible: hovered
            ToolTip.text: checked ? qsTr("Hide lyrics drawer") : qsTr("Show lyrics drawer")
            onClicked: root.screenState.dashboardLyrics = internalChecked
        }

        IconButton {
            type: IconButton.Text
            isToggle: true
            isRound: true
            checked: root.screenState.dashboardLyricsExpanded
            icon: "view_agenda"
            ToolTip.visible: hovered
            ToolTip.text: checked ? qsTr("Use single-line lyrics") : qsTr("Show full lyrics")
            onClicked: root.screenState.dashboardLyricsExpanded = internalChecked
        }

        IconButton {
            type: IconButton.Text
            isToggle: true
            isRound: true
            checked: root.screenState.dashboardLyricsPinned
            icon: "push_pin"
            ToolTip.visible: hovered
            ToolTip.text: checked ? qsTr("Unpin lyrics") : qsTr("Pin lyrics")
            onClicked: root.screenState.dashboardLyricsPinned = internalChecked
        }
    }

    WordbookMenu {
        id: bookMenu

        attachTo: wordbookButton
        thisSideX: Menu.Right
        marginY: Tokens.spacing.small
    }
}
