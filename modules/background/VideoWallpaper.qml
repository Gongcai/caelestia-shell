import QtQuick
import QtMultimedia
import qs.services
import qs.utils as Utils

Item {
    id: root

    property string source
    readonly property bool ready: output.videoSink.videoSize.width > 0 && output.videoSink.videoSize.height > 0

    function shouldPlay(): bool {
        return visible && !!source && !GameMode.enabled;
    }

    function syncPlayback(): void {
        if (!shouldPlay()) {
            player.pause();
            return;
        }

        if (player.playbackState !== MediaPlayer.PlayingState)
            player.play();
    }

    onVisibleChanged: syncPlayback()
    onSourceChanged: syncPlayback()
    Component.onCompleted: syncPlayback()
    Component.onDestruction: {
        player.stop();
        player.videoOutput = null;
        player.source = "";
    }

    Connections {
        function onEnabledChanged(): void {
            root.syncPlayback();
        }

        target: GameMode
    }

    VideoOutput {
        id: output

        anchors.fill: parent
        fillMode: VideoOutput.PreserveAspectCrop
        endOfStreamPolicy: VideoOutput.KeepLastFrame
    }

    MediaPlayer {
        id: player

        source: Utils.Paths.toFileUrl(root.source)
        videoOutput: output
        audioOutput: null
        loops: MediaPlayer.Infinite

        onErrorOccurred: (error, errorString) => console.warn(`Failed to play video wallpaper: ${errorString}`)
    }
}
