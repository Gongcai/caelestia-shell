pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.containers
import qs.components.controls
import qs.services

Item {
    id: root

    required property ScreenState screenState

    readonly property var historyItems: {
        const history = Vocabulary.history;
        const items = [];
        for (let i = history.length - 1; i >= 0; --i)
            items.push(history[i]);
        return items;
    }

    ColumnLayout {
        id: layout

        anchors.fill: parent
        anchors.margins: Tokens.padding.small
        spacing: Tokens.spacing.small

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            IconTextButton {
                id: bookSelector

                Layout.fillWidth: true
                type: IconTextButton.Tonal
                icon: "library_books"
                text: Vocabulary.currentBook?.name ?? qsTr("Vocabulary")
                onClicked: bookMenu.expanded = !bookMenu.expanded
            }

            StyledRect {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: countLabel.implicitWidth + Tokens.padding.medium * 2
                implicitHeight: countLabel.implicitHeight + Tokens.padding.extraSmall * 2
                radius: Tokens.rounding.full
                color: Colours.palette.m3secondaryContainer

                StyledText {
                    id: countLabel

                    anchors.centerIn: parent
                    text: qsTr("%1 words").arg(Vocabulary.wordCount)
                    color: Colours.palette.m3onSecondaryContainer
                    font: Tokens.font.label.medium
                }
            }

            IconButton {
                type: IconButton.Text
                isRound: true
                icon: "lyrics"
                ToolTip.visible: hovered
                ToolTip.text: qsTr("Switch to lyrics mode")
                onClicked: root.screenState.dashboardLyricsWordMode = false
            }
        }

        StyledRect {
            id: heroCard

            Layout.fillWidth: true
            implicitHeight: heroLayout.implicitHeight + heroLayout.anchors.margins * 2
            radius: Tokens.rounding.medium
            color: Colours.palette.m3surfaceContainerHigh

            ColumnLayout {
                id: heroLayout

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Tokens.padding.medium
                spacing: Tokens.spacing.extraSmall

                StyledText {
                    Layout.fillWidth: true
                    text: Vocabulary.currentWord?.word ?? (Vocabulary.loading ? qsTr("Loading vocabulary...") : qsTr("No words available"))
                    color: Vocabulary.currentWord ? Colours.palette.m3onSurface : Colours.palette.m3outline
                    font: Tokens.font.headline.medium
                    wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                }

                StyledText {
                    Layout.fillWidth: true
                    visible: text.length > 0
                    text: Vocabulary.currentWord?.phonetic ?? ""
                    color: Colours.palette.m3primary
                    font: Tokens.font.title.medium
                    wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                }

                StyledText {
                    Layout.fillWidth: true
                    text: Vocabulary.currentWord?.trans ?? ""
                    color: Colours.palette.m3onSurfaceVariant
                    font: Tokens.font.body.medium
                    wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            IconTextButton {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                type: IconTextButton.Tonal
                icon: "skip_previous"
                text: qsTr("Previous")
                disabled: Vocabulary.wordCount === 0
                onClicked: Vocabulary.previous()
            }

            IconTextButton {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                type: IconTextButton.Filled
                icon: "shuffle"
                text: qsTr("Random")
                disabled: Vocabulary.wordCount === 0
                onClicked: Vocabulary.nextRandom()
            }

            IconTextButton {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                type: IconTextButton.Tonal
                icon: "skip_next"
                text: qsTr("Next")
                disabled: Vocabulary.wordCount === 0
                onClicked: Vocabulary.next()
            }
        }

        StyledText {
            Layout.fillWidth: true
            visible: Vocabulary.history.length > 0
            text: qsTr("Recent words")
            color: Colours.palette.m3onSurfaceVariant
            font: Tokens.font.label.medium
        }

        StyledListView {
            id: historyList

            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 64
            visible: Vocabulary.history.length > 0
            clip: true
            spacing: Tokens.spacing.extraSmall
            model: root.historyItems

            StyledScrollBar.vertical: StyledScrollBar {
                flickable: historyList
            }

            delegate: StyledRect {
                id: historyRow

                required property var modelData
                required property int index
                readonly property int historyIndex: Vocabulary.history.length - 1 - index
                readonly property bool current: historyIndex === Vocabulary.historyIndex

                anchors.left: historyList.contentItem.left
                anchors.right: historyList.contentItem.right
                anchors.rightMargin: Tokens.spacing.small
                implicitHeight: historyRowContent.implicitHeight + Tokens.padding.small * 2
                radius: Tokens.rounding.small
                color: historyRow.current ? Colours.palette.m3primaryContainer : Colours.palette.m3surfaceContainer

                StateLayer {
                    anchors.fill: parent
                    radius: historyRow.radius
                    color: historyRow.current ? Colours.palette.m3onPrimaryContainer : Colours.palette.m3onSurface
                    onClicked: Vocabulary.selectHistory(historyRow.historyIndex)
                }

                RowLayout {
                    id: historyRowContent

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: Tokens.padding.medium
                    anchors.rightMargin: Tokens.padding.medium
                    spacing: Tokens.spacing.small

                    StyledText {
                        Layout.maximumWidth: historyRowContent.width * 0.45
                        text: historyRow.modelData.word
                        color: historyRow.current ? Colours.palette.m3onPrimaryContainer : Colours.palette.m3onSurface
                        font: Tokens.font.title.small
                        elide: Text.ElideRight
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: historyRow.modelData.trans
                        color: historyRow.current ? Colours.palette.m3onPrimaryContainer : Colours.palette.m3onSurfaceVariant
                        font: Tokens.font.body.small
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }

    WordbookMenu {
        id: bookMenu

        attachTo: bookSelector
        attachSideX: Menu.Left
        thisSideX: Menu.Left
        marginY: Tokens.spacing.small
    }
}
