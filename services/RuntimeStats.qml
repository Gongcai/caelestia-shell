pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.utils

Singleton {
    id: root

    readonly property string logCategory: "caelestia.runtime.memory"
    readonly property bool enabled: /^(1|true|yes|on)$/i.test(Quickshell.env("CAELESTIA_LOG_MEMORY"))
    readonly property int sampleInterval: Math.max(1000, parseInt(Quickshell.env("CAELESTIA_LOG_MEMORY_INTERVAL") || "60000", 10) || 60000)
    property int samples
    property int startRssKb
    property int lastRssKb
    property int peakRssKb

    function keyCount(value: var): int {
        return value ? Object.keys(value).length : 0;
    }

    function runtimeState(): string {
        const screens = Screens.screens || [];
        const wallpapers = screens.map(screen => ({
                    name: screen.name,
                    path: Wallpapers.pathForScreen(screen.name),
                    video: Images.isValidVideoByName(Wallpapers.pathForScreen(screen.name))
                }));
        const glassDisabled = /^(1|true|yes|on)$/i.test(Quickshell.env("CAELESTIA_DISABLE_DESKTOP_GLASS"));
        const blurDisabled = /^(1|true|yes|on)$/i.test(Quickshell.env("CAELESTIA_DISABLE_DESKTOP_GLASS_BLUR"));
        return "screens=" + screens.length + " glass_entries=" + (MaterialBlur.entries?.length ?? 0) + " desktop_glass=" + (glassDisabled ? "disabled" : "enabled") + " desktop_glass_blur=" + (glassDisabled || blurDisabled ? "disabled" : "enabled") + " notifs=" + (Notifs.list?.length ?? 0) + " notifs_open=" + (Notifs.notClosed?.length ?? 0) + " clipboard=" + (Clipboard.list?.length ?? 0) + " clipboard_pending=" + (Clipboard.pendingThumbs?.length ?? 0) + " clipboard_thumb_cache=" + keyCount(Clipboard.readyThumbs) + " ffmpeg_hw=" + (Quickshell.env("QT_FFMPEG_DECODING_HW_DEVICE_TYPES") || "unset") + " wallpapers=" + JSON.stringify(wallpapers);
    }

    function statusValue(content: string, key: string): int {
        const match = content.match(new RegExp("^" + key + ":\\s+(\\d+)", "m"));
        return match ? parseInt(match[1], 10) : 0;
    }

    function mib(kb: int): string {
        return (kb / 1024).toFixed(1);
    }

    function sample(): void {
        statusFile.reload();
        const status = statusFile.text();
        if (!status)
            return;

        const rssKb = statusValue(status, "VmRSS");
        const vmSizeKb = statusValue(status, "VmSize");
        const vmHwmKb = statusValue(status, "VmHWM");
        const anonKb = statusValue(status, "RssAnon");
        const fileKb = statusValue(status, "RssFile");
        const shmemKb = statusValue(status, "RssShmem");
        const dataKb = statusValue(status, "VmData");
        const threads = statusValue(status, "Threads");
        smapsFile.reload();
        const rollup = smapsFile.text();
        const pssKb = statusValue(rollup, "Pss");
        const privateDirtyKb = statusValue(rollup, "Private_Dirty");
        const anonymousKb = statusValue(rollup, "Anonymous");
        const anonHugePagesKb = statusValue(rollup, "AnonHugePages");
        const sharedCleanKb = statusValue(rollup, "Shared_Clean");

        if (samples === 0) {
            startRssKb = rssKb;
            peakRssKb = rssKb;
        }

        const deltaStartKb = rssKb - startRssKb;
        const deltaLastKb = samples === 0 ? 0 : rssKb - lastRssKb;
        peakRssKb = Math.max(peakRssKb, rssKb);
        lastRssKb = rssKb;
        samples++;

        console.info(logCategory, "sample=" + samples + " rss=" + mib(rssKb) + "MiB" + " vm=" + mib(vmSizeKb) + "MiB" + " hwm=" + mib(vmHwmKb) + "MiB" + " anon=" + mib(anonKb) + "MiB" + " file=" + mib(fileKb) + "MiB" + " shmem=" + mib(shmemKb) + "MiB" + " data=" + mib(dataKb) + "MiB" + " pss=" + mib(pssKb) + "MiB" + " private_dirty=" + mib(privateDirtyKb) + "MiB" + " anonymous=" + mib(anonymousKb) + "MiB" + " anon_huge=" + mib(anonHugePagesKb) + "MiB" + " shared_clean=" + mib(sharedCleanKb) + "MiB" + " threads=" + threads + " delta_start=" + mib(deltaStartKb) + "MiB" + " delta_last=" + mib(deltaLastKb) + "MiB" + " peak=" + mib(peakRssKb) + "MiB" + " " + runtimeState());
    }

    FileView {
        id: statusFile

        path: "/proc/self/status"
        blockLoading: true
        printErrors: false
    }

    FileView {
        id: smapsFile

        path: "/proc/self/smaps_rollup"
        blockLoading: true
        printErrors: false
    }

    Timer {
        interval: root.sampleInterval
        running: root.enabled
        repeat: true
        triggeredOnStart: true
        onTriggered: root.sample()
    }
}
