import QtQuick
import Quickshell
import Caelestia.Config
import qs.services

Scope {
    Component.onCompleted: {
        // Force certain singletons to load on shell init instead of lazily

        IdleInhibitor;
        GameMode;
        Notifs;
        Players;
        DesktopTimers;
        Brightness;
        Weather.reload();

        if (Quickshell.env("CAELESTIA_LOG_MEMORY"))
            RuntimeStats;

        if (GlobalConfig.utilities.vpn.enabled)
            VPN;
    }
}
