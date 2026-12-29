import QtQuick
import QtMultimedia
import Caelestia.Internal
import qs.services
import qs.utils as Utils

Item {
    id: root

    property string source
    readonly property bool ready: output.videoSink.videoSize.width > 0 && output.videoSink.videoSize.height > 0

    VideoOutput {
        id: output

        anchors.fill: parent
        fillMode: VideoOutput.PreserveAspectCrop
        endOfStreamPolicy: VideoOutput.KeepLastFrame
    }

    // One decoder per source is shared between screens, so a second monitor
    // showing the same video does not spawn another playback pipeline.
    SharedVideoPlayer {
        source: Utils.Paths.toFileUrl(root.source)
        sink: output.videoSink
        active: root.visible && !!root.source && !GameMode.enabled
    }
}
