pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Caelestia.Blobs
import Caelestia.Config
import qs.components
import qs.components.containers
import qs.components.effects
import qs.services
import qs.modules.bar
import qs.modules.launchpad as Launchpad

StyledWindow {
    id: root

    readonly property alias bar: bar
    readonly property alias interactionWrapper: interactions
    readonly property alias panels: panels

    readonly property ScreenState screenState: ShellState.forScreen(screen)
    readonly property var dock: ShellState.componentsFor(screen)?.dock ?? null

    readonly property HyprlandMonitor monitor: Hypr.monitorFor(screen)
    readonly property bool hasSpecialWorkspace: (monitor?.lastIpcObject.specialWorkspace?.name.length ?? 0) > 0
    readonly property bool hasFullscreenOnNormalWs: monitor?.activeWorkspace?.toplevels.values.some(t => t.lastIpcObject.fullscreen > 1) ?? false
    readonly property bool hasFullscreen: {
        if (hasSpecialWorkspace) {
            const specialName = monitor?.lastIpcObject.specialWorkspace?.name;
            if (!specialName)
                return false;
            const specialWs = Hypr.workspaces.values.find(ws => ws.name === specialName);
            return specialWs?.toplevels.values.some(t => t.lastIpcObject.fullscreen > 1) ?? false;
        }
        return hasFullscreenOnNormalWs;
    }

    property real fsTransitionProg: hasFullscreen ? 1 : 0
    readonly property real sdfBorderOffset: 2 * fsTransitionProg // SDFs joins are not exact, so offset by 2px to ensure nothing shows
    readonly property real borderThickness: contentItem.Config.border.thickness * (1 - fsTransitionProg)
    readonly property real borderRounding: contentItem.Config.border.rounding * (1 - fsTransitionProg)
    readonly property real shadowOpacity: 0.7 * (1 - fsTransitionProg)
    readonly property real borderLayoutThickness: hasFullscreen ? 0 : contentItem.Config.border.thickness

    property color surfaceColour: Colours.tPalette.m3surface

    // Keep the Hyprland grab alive for one frame after a drawer closes. This
    // lets keyboard focus settle before release and prevents a stale clear
    // event from cancelling a quick reopen.
    readonly property bool focusGrabWanted: {
        const s = root.screenState;
        const conf = root.contentItem.Config;
        if (s.launchpad || (s.launcher && conf.launcher.enabled) || (s.session && conf.session.enabled) || (s.sidebar && conf.sidebar.enabled))
            return true;
        if (!conf.dashboard.showOnHover && s.dashboard && conf.dashboard.enabled)
            return true;
        if (!conf.quickpanel.showOnHover && s.quickpanel && conf.quickpanel.enabled)
            return true;
        if (s.dashboardLyrics && !s.dashboardLyricsPinned && conf.dashboard.enabled)
            return true;
        return panels.popouts.currentName.startsWith("traymenu") && (panels.popouts.current as StackView)?.depth > 1;
    }

    property bool focusGrabHeld

    function syncFocusGrab(): void {
        if (focusGrabWanted) {
            focusGrabRelease.stop();
            focusGrabHeld = true;
        } else if (focusGrabHeld) {
            focusGrabRelease.restart();
        }
    }

    onFocusGrabWantedChanged: syncFocusGrab()
    Component.onCompleted: syncFocusGrab()

    Timer {
        id: focusGrabRelease

        interval: 50
        onTriggered: {
            if (!root.focusGrabWanted)
                root.focusGrabHeld = false;
        }
    }

    readonly property int dragMaskPadding: {
        if (focusGrab.active || panels.popouts.isDetached)
            return 0;

        if (monitor?.lastIpcObject.specialWorkspace?.name || monitor?.activeWorkspace?.lastIpcObject.windows > 0)
            return 0;

        const thresholds = [];
        for (const panel of ["dashboard", "quickpanel", "launcher", "session", "sidebar"])
            if (contentItem.Config[panel].enabled)
                thresholds.push(contentItem.Config[panel].dragThreshold);
        return Math.max(...thresholds);
    }

    onHasFullscreenChanged: {
        screenState.launcher = false;
        screenState.session = false;
        screenState.dashboard = false;
        screenState.dashboardLyrics = false;
        screenState.quickpanel = false;
        screenState.launchpad = false;
        panels.popouts.close();
    }

    name: "drawers"
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: (fsTransitionProg > 0 && contentItem.Config.general.showOverFullscreen) || (hasSpecialWorkspace && hasFullscreenOnNormalWs) ? WlrLayer.Overlay : WlrLayer.Top
    WlrLayershell.keyboardFocus: screenState.launcher || screenState.session || screenState.launchpad || screenState.quickpanel ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    mask: screenState.launchpad ? null : hasFullscreen ? emptyRegion : regions

    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true

    MaterialBlurRegions {
        targetWindow: root
    }

    Behavior on fsTransitionProg {
        Anim {}
    }

    Behavior on surfaceColour {
        CAnim {}
    }

    Region {
        id: emptyRegion

        x: panels.notifications.x + bar.contentOffset
        y: panels.notifications.y + root.borderThickness
        width: panels.notifications.width
        height: panels.notifications.height

        Region {
            x: panels.osdWrapper.x + bar.contentOffset
            y: panels.osdWrapper.y + root.borderThickness
            width: panels.osdWrapper.width * (1 - panels.osd.offsetScale) + root.borderThickness
            height: panels.osd.height
        }
    }

    Regions {
        id: regions

        bar: bar
        panels: panels
        win: root
    }

    HyprlandFocusGrab {
        id: focusGrab

        active: root.focusGrabHeld
        windows: [root, launchpadWindow]
        onCleared: {
            root.screenState.launcher = false;
            root.screenState.launchpad = false;
            root.screenState.session = false;
            root.screenState.sidebar = false;
            if (!panels.dashboard.modalActive)
                root.screenState.dashboard = false;
            root.screenState.quickpanel = false;
            if (!root.screenState.dashboardLyricsPinned)
                root.screenState.dashboardLyrics = false;
            panels.popouts.hasCurrent = false;
            bar.closeTray();
        }
    }

    StyledRect {
        anchors.fill: parent
        opacity: (root.screenState.session && Config.session.enabled) || panels.popouts.detachedMode !== "" ? 0.5 : 0
        color: Colours.palette.m3scrim

        Behavior on opacity {
            Anim {
                type: Anim.SlowEffects
            }
        }
    }

    Item {
        anchors.fill: parent
        visible: !root.screenState.launchpad
        opacity: Colours.transparency.enabled ? 0.14 : 1
        layer.enabled: opacity < 1

        BlobGroup {
            id: blobGroup

            color: root.surfaceColour
            smoothing: root.contentItem.Config.border.smoothing
        }

        BlobInvertedRect {
            anchors.fill: parent
            anchors.margins: -50 // Make border thicker to smooth out bulge from closed drawers
            group: blobGroup
            radius: root.borderRounding
            borderLeft: (bar.onRight ? root.borderThickness : bar.implicitWidth) - anchors.margins - root.sdfBorderOffset
            borderRight: (bar.onRight ? bar.implicitWidth : root.borderThickness) - anchors.margins - root.sdfBorderOffset
            borderTop: root.borderThickness - anchors.margins - root.sdfBorderOffset
            borderBottom: root.borderThickness - anchors.margins - root.sdfBorderOffset
        }

        PanelBg {
            id: dashBg

            panel: panels.dashboard
            deformAmount: 0.1
        }

        PanelBg {
            id: quickpanelBg

            panel: panels.quickpanel
            deformAmount: 0.1
        }

        PanelBg {
            id: dashLyricsBg

            panel: panels.dashboardLyrics
            deformAmount: 0.08
        }

        PanelBg {
            id: launcherBg

            panel: panels.launcher
            deformAmount: 0.1
        }

        PanelBg {
            id: sessionBg

            panel: panels.sessionWrapper
            deformAmount: 0.2
            x: panels.sessionWrapper.x + panels.session.x + bar.contentOffset
            implicitWidth: panels.session.width
        }

        PanelBg {
            id: sidebarBg

            panel: panels.sidebar
            deformAmount: 0.03
            implicitHeight: panel.height * (1 / rawDeformMatrix.m22) + 2
            exclude: panels.sidebar.offsetScale > 0.08 ? [] : [utilsBg]
            bottomLeftRadius: Math.max(0, Math.min(1, panels.sidebar.offsetScale / 0.3)) * radius
        }

        PanelBg {
            id: osdBg

            panel: panels.osdWrapper
            deformAmount: 0.25
            x: panels.osdWrapper.x + panels.osd.x + bar.contentOffset
            implicitWidth: panels.osd.width
        }

        PanelBg {
            id: notifsBg

            panel: panels.notifications
        }

        PanelBg {
            id: utilsBg

            panel: panels.utilities
            deformAmount: panels.sidebar.visible ? 0.1 : 0.15
            exclude: panels.sidebar.offsetScale > 0.08 ? [] : [sidebarBg]
            topLeftRadius: Math.max(0, Math.min(1, panels.sidebar.offsetScale / 0.3)) * radius
        }

        PanelBg {
            id: popoutBg

            // Extra width to prevent vertical movement deformation partially detaching panel from bar
            property real extraWidth: panels.popouts.isDetached ? 0 : 0.2

            panel: panels.popoutsWrapper
            deformAmount: panels.popouts.isDetached ? 0.05 : panels.popouts.hasCurrent ? 0.15 : 0.1
            // Keep the deformation buffer on the bar side.  The panel is
            // right-anchored when the bar is on the right, so its left edge
            // must stay fixed while the extra width grows toward the bar.
            x: panels.popoutsWrapper.x + panels.popouts.x + bar.contentOffset - (bar.onRight ? 0 : panels.popouts.width * extraWidth)
            implicitWidth: panels.popouts.width * (1 + extraWidth)

            Behavior on extraWidth {
                Anim {}
            }
        }

        BlobRect {
            id: dockBg

            property var dock: root.dock

            group: blobGroup
            visible: !!dock && dock.visible && dock.dockConfig.enabled && dock.dockConfig.background && dock.itemCount > 0
            x: dock ? dock.screenSurfaceX : 0
            y: dock ? dock.screenSurfaceY : 0
            width: dock ? dock.screenSurfaceWidth : 0
            height: dock ? dock.screenSurfaceHeight : 0
            opacity: dock?.visible && dock?.revealed ? 1 : 0
            radius: Tokens.rounding.extraLarge
            deformScale: (0.1 * Config.appearance.deformScale) / 10000

            Behavior on x { Anim { type: Anim.DefaultEffects } }
            Behavior on y { Anim { type: Anim.DefaultEffects } }
            Behavior on opacity { NumberAnimation { duration: dock?.revealed ? 180 : 220; easing.type: Easing.OutCubic } }
        }

        MaterialSurface {
            target: dockBg
            active: dockBg.visible
        }
    }

    Interactions {
        id: interactions
        visible: !root.screenState.launchpad

        screen: root.screen
        popouts: panels.popouts
        screenState: root.screenState
        panels: panels
        bar: bar
        borderThickness: root.borderLayoutThickness
        fullscreen: root.hasFullscreen

        Panels {
            id: panels

            screen: root.screen
            screenState: root.screenState
            bar: bar
            borderThickness: root.borderThickness

            utilities.horizontalStretch: (sidebarBg.rawDeformMatrix.m11 - 1) / 2 + 1
            utilities.deformMatrix: utilsBg.rawDeformMatrix

            dashboard.transform: Matrix4x4 {
                matrix: dashBg.deformMatrix
            }
            quickpanel.transform: Matrix4x4 {
                matrix: quickpanelBg.deformMatrix
            }
            dashboardLyrics.transform: Matrix4x4 {
                matrix: dashLyricsBg.deformMatrix
            }
            launcher.transform: Matrix4x4 {
                matrix: launcherBg.deformMatrix
            }
            session.transform: Matrix4x4 {
                matrix: sessionBg.deformMatrix
            }
            sidebar.transform: Matrix4x4 {
                matrix: sidebarBg.deformMatrix
            }
            osd.transform: Matrix4x4 {
                matrix: osdBg.deformMatrix
            }
            notifications.transform: Matrix4x4 {
                matrix: notifsBg.deformMatrix
            }
            utilities.transform: Matrix4x4 {
                matrix: utilsBg.deformMatrix
            }
            popouts.transform: Matrix4x4 {
                matrix: popoutBg.deformMatrix
            }
        }

        BarWrapper {
            id: bar

            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.left: bar.onRight ? undefined : parent.left
            anchors.right: bar.onRight ? parent.right : undefined

            screen: root.screen
            screenState: root.screenState
            popouts: panels.popouts

            fullscreen: root.hasFullscreen
        }
    }

    Launchpad.Window {
        id: launchpadWindow

        screen: root.screen
        screenState: root.screenState
    }

    ShellState.ComponentRef {
        screen: root.screen
        slot: "rootWindow"
        component: root
    }

    ShellState.ComponentRef {
        screen: root.screen
        slot: "interactionWrapper"
        component: interactions
    }

    ShellState.ComponentRef {
        screen: root.screen
        slot: "bar"
        component: bar
    }

    ShellState.ComponentRef {
        screen: root.screen
        slot: "panels"
        component: panels
    }

    component PanelBg: BlobRect {
        required property Item panel
        property real deformAmount: 0.15

        group: blobGroup
        x: panel.x + bar.contentOffset
        y: panel.y + root.borderThickness
        implicitWidth: panel.width
        implicitHeight: panel.height
        radius: Tokens.rounding.extraLarge
        deformScale: (deformAmount * Config.appearance.deformScale) / 10000
    }
}
