pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import qs.components
import qs.components.filedialog
import qs.components.images
import qs.services
import qs.utils

Item {
    id: root

    property string source: Wallpapers.current
    property CachingImage current
    property CachingImage pending
    property bool completed
    readonly property bool ready: current?.status === Image.Ready
    readonly property bool transitioning: !!pending || (ready && current.opacity < 1)

    function clearImage(image: CachingImage): void {
        if (image)
            image.destroy();
    }

    function promotePending(image: CachingImage): void {
        if (pending !== image || image.status !== Image.Ready)
            return;

        const previous = current;
        current = image;
        pending = null;
        image.fadeIn();
        if (previous)
            previous.fadeOutAndDestroy();
    }

    function syncSource(): void {
        clearImage(pending);
        pending = null;

        if (!source) {
            clearImage(current);
            current = null;
            return;
        }

        const next = imgComp.createObject(root, {
            path: source
        });
        if (!next) {
            console.warn("caelestia.background.wallpaper", "Failed to create wallpaper image");
            return;
        }

        pending = next;
        if (next.status === Image.Error) {
            pending = null;
            next.destroy();
        } else {
            promotePending(next);
        }
    }

    onSourceChanged: {
        if (completed)
            syncSource();
    }

    Component.onCompleted: {
        completed = true;
        syncSource();
    }

    Loader {
        asynchronous: true
        anchors.fill: parent

        active: root.completed && !root.source

        sourceComponent: StyledRect {
            color: Colours.palette.m3surfaceContainer

            Row {
                anchors.centerIn: parent
                spacing: Tokens.spacing.largeIncreased

                MaterialIcon {
                    text: "sentiment_stressed"
                    color: Colours.palette.m3onSurfaceVariant
                    fontStyle: Tokens.font.icon.builders.extraLarge.scale(5).build()
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Tokens.spacing.small

                    StyledText {
                        text: qsTr("Wallpaper missing?")
                        color: Colours.palette.m3onSurfaceVariant
                        font: Tokens.font.body.builders.large.size(28 * 2).weight(Font.Bold).build()
                    }

                    StyledRect {
                        implicitWidth: selectWallText.implicitWidth + Tokens.padding.extraLargeIncreased
                        implicitHeight: selectWallText.implicitHeight + Tokens.padding.small

                        radius: Tokens.rounding.full
                        color: Colours.palette.m3primary

                        FileDialog {
                            id: dialog

                            title: qsTr("Select a wallpaper")
                            filterLabel: qsTr("Image files")
                            filters: Images.validImageExtensions
                            onAccepted: path => Wallpapers.setWallpaper(path)
                        }

                        StateLayer {
                            radius: parent.radius
                            color: Colours.palette.m3onPrimary
                            onClicked: dialog.open()
                        }

                        StyledText {
                            id: selectWallText

                            anchors.centerIn: parent

                            text: qsTr("Set it now!")
                            color: Colours.palette.m3onPrimary
                            font: Tokens.font.body.large
                        }
                    }
                }
            }
        }
    }

    Component {
        id: imgComp

        CachingImage {
            id: img

            anchors.fill: parent

            // Full-screen wallpapers are not reused often enough to keep in
            // the process-wide image cache. This also bounds memory after
            // repeated wallpaper changes.
            cache: false
            opacity: 0

            function fadeIn(): void {
                fadeInAnim.stop();
                opacity = 0;
                fadeInAnim.start();
            }

            function fadeOutAndDestroy(): void {
                fadeInAnim.stop();
                fadeOutAnim.start();
            }

            onStatusChanged: {
                if (status === Image.Ready)
                    root.promotePending(img);
                else if (status === Image.Error && root.pending === img) {
                    root.pending = null;
                    img.destroy();
                }
            }

            Anim on opacity {
                id: fadeInAnim

                type: Anim.SlowEffects
                running: false
                from: 0
                to: 1
            }

            SequentialAnimation {
                id: fadeOutAnim

                running: false

                Anim {
                    target: img
                    property: "opacity"
                    type: Anim.SlowEffects
                    to: 0
                }
                ScriptAction {
                    script: img.destroy()
                }
            }
        }
    }
}
