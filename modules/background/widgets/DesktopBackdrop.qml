pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Window
import Quickshell

Item {
    id: root

    required property Item wallpaper
    property bool active
    property bool available
    property bool animated
    property string revisionKey
    property bool completed
    property int revision
    readonly property real pixelRatio: Screen.devicePixelRatio
    readonly property int maxTextureDimension: Math.max(256, parseInt(Quickshell.env("CAELESTIA_GLASS_CAPTURE_MAX") || "2048", 10) || 2048)
    readonly property bool glassDisabled: /^(1|true|yes|on)$/i.test(Quickshell.env("CAELESTIA_DISABLE_DESKTOP_GLASS"))
    readonly property bool sampling: !glassDisabled && active && available && visible && wallpaper.width > 0 && wallpaper.height > 0
    // While the wallpaper animates, the capture and every glass layer run
    // live: a live layer re-renders whenever its source changed, so the glass
    // follows the video's own frame rate with no timer and no redundant work
    // on frames where the wallpaper did not change. Static wallpapers stay
    // non-live and are refreshed explicitly through revision.
    readonly property bool live: sampling && animated
    readonly property ShaderEffectSource texture: capture

    function refresh(): void {
        if (!completed)
            return;
        revision++;
        if (sampling)
            capture.scheduleUpdate();
    }

    onSamplingChanged: refresh()
    onWallpaperChanged: refresh()
    onRevisionKeyChanged: refresh()
    onAnimatedChanged: refresh()
    onPixelRatioChanged: refresh()
    onWidthChanged: refresh()
    onHeightChanged: refresh()
    Component.onCompleted: {
        completed = true;
        refresh();
    }

    ShaderEffectSource {
        id: capture

        visible: false
        sourceItem: root.sampling ? root.wallpaper : null
        live: root.live
        smooth: true
        // Glass samples this at roughly 1:1; a mipmap would keep another
        // full-screen texture chain alive for little visual benefit.
        mipmap: false
        textureSize: {
            const width = Math.max(1, Math.round(root.wallpaper.width * root.pixelRatio));
            const height = Math.max(1, Math.round(root.wallpaper.height * root.pixelRatio));
            const scale = Math.min(1, root.maxTextureDimension / Math.max(width, height));
            return Qt.size(Math.max(1, Math.round(width * scale)), Math.max(1, Math.round(height * scale)));
        }
    }
}
