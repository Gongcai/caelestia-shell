pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.components.containers

Singleton {
    id: root

    property alias enabled: props.enabled
    readonly property alias enabledSince: props.enabledSince

    onEnabledChanged: {
        if (enabled)
            props.enabledSince = new Date();
    }

    PersistentProperties {
        id: props

        property bool enabled
        property date enabledSince

        reloadableId: "idleInhibitor"
    }

    Variants {
        model: props.enabled ? Quickshell.screens : []

        Scope {
            id: screenScope

            required property ShellScreen modelData

            StyledWindow {
                id: inhibitWindow

                screen: screenScope.modelData
                name: "idle-inhibitor"
                anchors.top: true
                anchors.left: true
                implicitWidth: 1
                implicitHeight: 1
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.exclusionMode: ExclusionMode.Ignore
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
                mask: Region {}

                IdleInhibitor {
                    window: inhibitWindow
                }
            }
        }
    }

    IpcHandler {
        function isEnabled(): bool {
            return props.enabled;
        }

        function toggle(): void {
            props.enabled = !props.enabled;
        }

        function enable(): void {
            props.enabled = true;
        }

        function disable(): void {
            props.enabled = false;
        }

        target: "idleInhibitor"
    }
}
