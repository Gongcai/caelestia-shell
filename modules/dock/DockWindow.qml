pragma ComponentBehavior: Bound

// Adapted from Serpantinum's dock; modified for Caelestia Shell on 2026-10-18.
// Copyright (C) 2026 Illia Miroshnichenko. Licensed under AGPL-3.0-or-later;
// see third_party/serpantinum/NOTICE.md.

import QtQuick
import Quickshell
import Quickshell.Wayland
import Caelestia.Config
import qs.components
import qs.services

PanelWindow {
    id: root

    readonly property var dockConfig: GlobalConfig.forScreen(screen.name).dock
    readonly property var screenConfig: GlobalConfig.forScreen(screen.name)
    readonly property var screenState: ShellState.forScreen(screen)
    readonly property var shellBar: ShellState.componentsFor(screen)?.bar ?? null
    readonly property bool vertical: dockConfig.position === "left" || dockConfig.position === "right"
    readonly property bool barOnSameEdge: vertical && dockConfig.position === screenConfig.bar.position && !!shellBar && shellBar.implicitWidth > screenConfig.border.thickness
    readonly property int barOffset: barOnSameEdge ? Math.round(shellBar.implicitWidth) : 0
    readonly property int iconSize: {
        const requested = Math.max(28, dockConfig.elementSize);
        if (dockConfig.overrideBoundsCorrection)
            return requested;
        const visibleItems = dockConfig.enableScrolling ? dockItems.slice(0, Math.max(1, dockConfig.visibleElements)) : dockItems;
        const separatorCount = visibleItems.filter(item => item.separator).length;
        const count = Math.max(1, visibleItems.length - separatorCount);
        const available = (vertical ? screen.height : screen.width) - edgeGap * 2 - contentItem.Tokens.padding.medium * 2
            - gap * Math.max(0, visibleItems.length - 1) - separatorCount;
        return Math.min(requested, Math.max(28, Math.floor(available / count)));
    }
    readonly property int gap: contentItem.Tokens.spacing.small
    readonly property int edgeGap: dockConfig.floating ? contentItem.Tokens.padding.medium : 0
    readonly property int fishEyeLift: 5
    readonly property int visualOverflow: Math.max(0, Math.ceil(
        iconSize * Math.max(0, dockConfig.hoverScale / 100 - 1) / 2
        + fishEyeLift + 2 - contentItem.Tokens.padding.medium
    ))
    readonly property int itemCount: dockItems.length
    readonly property int viewportCount: dockConfig.enableScrolling ? Math.max(1, dockConfig.visibleElements) : itemCount
    readonly property int viewportLength: itemsLength(dockItems.slice(0, Math.min(itemCount, viewportCount)))
    readonly property int dockThickness: iconSize + contentItem.Tokens.padding.medium * 2
    readonly property int surfaceLength: viewportLength + contentItem.Tokens.padding.medium * 2
    readonly property int surfaceWidth: vertical ? dockThickness : surfaceLength
    readonly property int surfaceHeight: vertical ? surfaceLength : dockThickness
    // Reserve transparent layer-surface space inward from the dock. Keep the
    // dock surface at its existing screen position so its input mask stays put.
    readonly property int panelThickness: dockThickness + edgeGap + (effectiveAutohide ? 2 : 0) + (vertical ? barOffset : 0) + visualOverflow
    readonly property bool fullscreenOnScreen: {
        const monitor = Hypr.monitors.values.find(item => item.name === screen.name);
        if (!monitor)
            return false;

        const specialName = monitor.lastIpcObject?.specialWorkspace?.name;
        const workspace = specialName ? Hypr.workspaces.values.find(item => item.name === specialName) : monitor.activeWorkspace;
        return workspace?.toplevels?.values?.some(window => !!window.fullscreen || window.lastIpcObject?.fullscreen > 1) ?? false;
    }
    readonly property bool workspaceBusy: {
        const activeWorkspace = Hypr.monitors.values.find(monitor => monitor.name === screen.name)?.activeWorkspace;
        return (activeWorkspace?.toplevels?.values?.length ?? 0) > 0;
    }
    readonly property bool effectiveAutohide: dockConfig.smartAutohide ? workspaceBusy : dockConfig.autohide
    property bool pointerOnDock
    property bool manuallyRevealed
    readonly property bool revealed: !effectiveAutohide || pointerOnDock || manuallyRevealed
    property real hoverPosition: -1
    property var autoHideTimer

    readonly property real surfaceBaseX: {
        if (!vertical)
            return (screen.width - surfaceWidth) / 2;
        if (dockConfig.position === "left")
            return edgeGap + barOffset;
        return panelThickness - surfaceWidth - edgeGap - barOffset;
    }
    readonly property real surfaceBaseY: {
        if (vertical)
            return (screen.height - surfaceHeight) / 2;
        if (dockConfig.position === "top")
            return edgeGap;
        return panelThickness - surfaceHeight - edgeGap - (effectiveAutohide ? 2 : 0);
    }
    readonly property real hiddenOffsetX: !vertical || revealed ? 0 : (dockConfig.position === "left" ? -surfaceWidth : surfaceWidth)
    readonly property real hiddenOffsetY: vertical || revealed ? 0 : (dockConfig.position === "top" ? -surfaceHeight : surfaceHeight)
    readonly property real screenSurfaceX: (vertical && dockConfig.position === "right" ? screen.width - panelThickness : 0) + surfaceBaseX + (!revealed ? hiddenOffsetX : 0)
    readonly property real screenSurfaceY: (!vertical && dockConfig.position === "bottom" ? screen.height - panelThickness : 0) + surfaceBaseY + (!revealed ? hiddenOffsetY : 0)
    readonly property real screenSurfaceWidth: surfaceWidth
    readonly property real screenSurfaceHeight: surfaceHeight + (!vertical && dockConfig.position === "bottom" && !dockConfig.floating ? 2 : 0)

    function stopAutoHide(): void {
        if (autoHideTimer)
            autoHideTimer.stop();
    }

    function scheduleAutoHide(): void {
        if (autoHideTimer && effectiveAutohide && !pointerOnDock)
            autoHideTimer.restart();
    }

    function normalizedId(value: string): string {
        return String(value || "").toLowerCase().replace(/\.desktop$/, "").replace(/[^a-z0-9]/g, "");
    }

    function itemsLength(items: var): int {
        let length = 0;
        for (const item of items)
            length += item.separator ? 1 : iconSize;
        return length + Math.max(0, items.length - 1) * gap;
    }

    function itemCenterAt(index: int): real {
        let position = 0;
        for (let i = 0; i < index; i++)
            position += (dockItems[i].separator ? 1 : iconSize) + gap;
        return position + (dockItems[index].separator ? 0.5 : iconSize / 2);
    }

    function updateHoverPosition(x: real, y: real): void {
        const layout = vertical ? dockColumn : dockRow;
        const point = layout.mapFromItem(dockSurface, x, y);
        hoverPosition = vertical ? point.y : point.x;
    }

    function windowsFor(item: var, includeOtherWorkspaces: bool): var {
        const target = normalizedId(item.id);
        const segments = String(item.id || "").replace(/\.desktop$/i, "").split(/[.\/_-]/).map(part => normalizedId(part)).filter(part => part.length > 2);
        const activeWorkspace = Hypr.monitors.values.find(monitor => monitor.name === screen.name)?.activeWorkspace;
        const scope = dockConfig.runningScope;
        return Hypr.toplevels.values.filter(window => {
            const ipc = window.lastIpcObject || {};
            const appClass = normalizedId(ipc.class || window.appId || "");
            if (!appClass || (appClass !== target && !segments.some(segment => appClass === segment || appClass.endsWith(segment))))
                return false;

            // Keep indicators and the running-app list scoped to the selected area,
            // but allow a pinned app click to find its window on another workspace.
            if (!includeOtherWorkspaces && scope === "workspace")
                return !activeWorkspace || window.workspace?.id === activeWorkspace.id;
            if (!includeOtherWorkspaces && scope === "output") {
                const monitor = window.workspace?.monitor;
                const monitorName = typeof monitor === "string" ? monitor : monitor?.name;
                return !monitorName || monitorName === screen.name;
            }
            return true;
        });
    }

    function appEntry(id: string): var {
        return DesktopEntries.byId(id) ?? DesktopEntries.applications.values.find(entry => normalizedId(entry.id) === normalizedId(id)) ?? null;
    }

    function launchpad(): void {
        if (screenState)
            screenState.launchpad = !screenState.launchpad;
    }

    function activate(item: var, modifiers: int): void {
        if (item.launchpad) {
            launchpad();
            return;
        }

        const windows = windowsFor(item, true);
        const forceLaunch = (modifiers & Qt.ShiftModifier) || (modifiers & Qt.ControlModifier) || !dockConfig.focusRunning;
        if (windows.length && !forceLaunch) {
            const focusedIndex = windows.findIndex(window => window === Hypr.activeToplevel);
            const target = windows[(focusedIndex + 1) % windows.length];
            const address = target.address ?? target.lastIpcObject?.address;
            if (address) {
                const formattedAddress = String(address).startsWith("0x") ? address : `0x${address}`;
                const workspace = target.workspace?.name;

                // focuswindow alone does not reliably change workspaces on Hyprland.
                // Switch first, then focus the target by address. Keep both paths in
                // sync with this shell's Lua dispatcher support.
                if (workspace && target.workspace?.id !== Hypr.activeWsId)
                    Hypr.dispatch(Hypr.usingLua ? `hl.dsp.focus({ workspace = ${JSON.stringify(String(workspace))} })` : `workspace ${workspace}`);

                Hypr.dispatch(Hypr.usingLua
                    ? `hl.dsp.focus({ window = "address:${formattedAddress}" })`
                    : `focuswindow address:${formattedAddress}`);
            }
            return;
        }

        const entry = appEntry(item.id);
        if (entry)
            Apps.launch(entry);
    }

    readonly property var dockItems: {
        const pinned = dockConfig.apps.values.map(app => ({
            id: app.id,
            name: app.name,
            comment: app.comment,
            icon: app.icon,
            launchpad: false
        }));
        const items = [{ id: "caelestia-launchpad", name: qsTr("Launchpad"), comment: qsTr("Applications"), icon: Qt.resolvedUrl("../../assets/dock/launchpad-tahoe.svg"), launchpad: true }, ...pinned];
        if (dockConfig.showRunningApps) {
            const pinnedIds = new Set(pinned.map(app => normalizedId(app.id)));
            const seen = new Set(pinnedIds);
            const running = [];
            for (const window of Hypr.toplevels.values) {
                const appClass = window.lastIpcObject?.class || window.appId || "";
                const normalized = normalizedId(appClass);
                if (!normalized || seen.has(normalized))
                    continue;
                if (pinned.some(app => windowsFor(app, false).includes(window)))
                    continue;
                const entry = appEntry(appClass) || DesktopEntries.applications.values.find(app => normalizedId(app.id).endsWith(normalized) || normalizedId(app.startupClass || "").endsWith(normalized));
                if (!entry)
                    continue;
                const scope = dockConfig.runningScope;
                const activeWorkspace = Hypr.monitors.values.find(monitor => monitor.name === screen.name)?.activeWorkspace;
                if (scope === "workspace" && activeWorkspace && window.workspace?.id !== activeWorkspace.id)
                    continue;
                if (scope === "output") {
                    const monitor = window.workspace?.monitor;
                    const monitorName = typeof monitor === "string" ? monitor : monitor?.name;
                    if (monitorName && monitorName !== screen.name)
                        continue;
                }
                seen.add(normalized);
                running.push({ id: entry.id, name: entry.name, icon: entry.icon, launchpad: false });
            }
            if (running.length > 0) {
                if (items.length > 0)
                    items.push({ id: "dock-separator", separator: true });
                items.push(...running);
            }
        }
        return items;
    }

    visible: dockConfig.enabled && !fullscreenOnScreen
    color: "transparent"
    anchors.top: vertical || dockConfig.position === "top"
    anchors.bottom: vertical || dockConfig.position === "bottom"
    anchors.left: vertical && dockConfig.position === "left" || !vertical
    anchors.right: vertical && dockConfig.position === "right" || !vertical

    implicitWidth: vertical ? panelThickness : screen.width
    implicitHeight: vertical ? screen.height : panelThickness

    WlrLayershell.namespace: "caelestia-dock"
    WlrLayershell.layer: dockConfig.onTop ? WlrLayer.Top : WlrLayer.Bottom
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.exclusionMode: ExclusionMode.Normal
    WlrLayershell.exclusiveZone: dockConfig.exclusive && !effectiveAutohide && !fullscreenOnScreen && itemCount > 0 ? dockThickness + edgeGap : 0

    mask: Region {
        Region {
            x: dockSurface.visible ? dockSurface.x : 0
            y: dockSurface.visible ? dockSurface.y : 0
            width: dockSurface.visible ? dockSurface.width : 0
            height: dockSurface.visible ? dockSurface.height : 0
        }

        Region {
            x: root.effectiveAutohide ? edgeSensor.x : 0
            y: root.effectiveAutohide ? edgeSensor.y : 0
            width: root.effectiveAutohide ? edgeSensor.width : 0
            height: root.effectiveAutohide ? edgeSensor.height : 0
        }
    }

    contentItem.Config.screen: screen.name
    contentItem.Tokens.screen: screen.name

    onRevealedChanged: if (revealed) stopAutoHide()

    onEffectiveAutohideChanged: {
        if (!effectiveAutohide) {
            manuallyRevealed = false;
            stopAutoHide();
        }
    }

    Timer {
        id: hideTimer
        interval: Math.max(0, root.dockConfig.autohideTimeout)
        onTriggered: root.manuallyRevealed = false
        Component.onCompleted: root.autoHideTimer = hideTimer
        Component.onDestruction: {
            if (root.autoHideTimer === hideTimer)
                root.autoHideTimer = null;
        }
    }

    Item {
        anchors.fill: parent

        MouseArea {
            id: edgeSensor
            visible: root.effectiveAutohide
            // Only reserve the edge segment occupied by the dock. A full-width
            // sensor makes every bottom-edge interaction reveal the dock and
            // competes with drawers and control panels on the same edge.
            x: root.vertical
                ? (root.dockConfig.position === "left" ? root.barOffset : parent.width - root.barOffset - width)
                : root.surfaceBaseX
            y: root.vertical
                ? root.surfaceBaseY
                : (root.dockConfig.position === "top" ? 0 : parent.height - height)
            width: root.vertical ? 2 : root.surfaceWidth
            height: root.vertical ? root.surfaceHeight : 2
            hoverEnabled: true
            onEntered: {
                root.manuallyRevealed = true;
                root.stopAutoHide();
            }
            onExited: {
                if (root.effectiveAutohide && !root.pointerOnDock)
                    root.scheduleAutoHide();
            }
        }

        StyledRect {
            id: dockSurface

            width: root.surfaceWidth
            height: root.surfaceHeight
            x: root.surfaceBaseX + root.hiddenOffsetX
            y: root.surfaceBaseY + root.hiddenOffsetY
            radius: Tokens.rounding.extraLarge
            color: "transparent"
            border.width: 0
            opacity: root.revealed ? 1 : 0
            visible: opacity > 0.01
            clip: false

            Behavior on x {
                Anim { type: Anim.DefaultEffects }
            }
            Behavior on y {
                Anim { type: Anim.DefaultEffects }
            }

            Behavior on opacity {
                NumberAnimation { duration: root.revealed ? 180 : 220; easing.type: Easing.OutCubic }
            }

            HoverHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onPointChanged: root.updateHoverPosition(point.position.x, point.position.y)
                onHoveredChanged: {
                    if (hovered) {
                        root.updateHoverPosition(point.position.x, point.position.y);
                        root.pointerOnDock = true;
                        root.stopAutoHide();
                    } else {
                        root.hoverPosition = -1;
                        root.pointerOnDock = false;
                        if (root.effectiveAutohide)
                            root.scheduleAutoHide();
                    }
                }
            }

            Flickable {
                id: viewport

                anchors.fill: parent
                anchors.margins: Tokens.padding.medium
                contentWidth: root.vertical ? width : root.itemsLength(root.dockItems)
                contentHeight: root.vertical ? root.itemsLength(root.dockItems) : height
                interactive: root.dockConfig.enableScrolling
                boundsBehavior: Flickable.StopAtBounds
                clip: false

                WheelHandler {
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    onWheel: event => {
                        if (!root.dockConfig.enableScrolling)
                            return;
                        const delta = root.vertical ? event.angleDelta.y : (event.angleDelta.y || event.angleDelta.x);
                        const step = root.iconSize + root.gap;
                        if (root.vertical)
                            viewport.contentY = Math.max(0, Math.min(viewport.contentHeight - viewport.height, viewport.contentY + (delta < 0 ? step : -step)));
                        else
                            viewport.contentX = Math.max(0, Math.min(viewport.contentWidth - viewport.width, viewport.contentX + (delta < 0 ? step : -step)));
                        event.accepted = true;
                    }
                }

                Row {
                    id: dockRow
                    visible: !root.vertical
                    spacing: root.gap
                    anchors.verticalCenter: parent.verticalCenter

                    Repeater {
                        model: root.dockItems
                        DockButton {
                            required property var modelData
                            required property int index
                            dock: root
                            item: modelData
                            modelIndex: index
                        }
                    }
                }

                Column {
                    id: dockColumn
                    visible: root.vertical
                    spacing: root.gap
                    anchors.horizontalCenter: parent.horizontalCenter

                    Repeater {
                        model: root.dockItems
                        DockButton {
                            required property var modelData
                            required property int index
                            dock: root
                            item: modelData
                            modelIndex: index
                        }
                    }
                }
            }
        }
    }

    ShellState.ComponentRef {
        screen: root.screen
        slot: "dock"
        component: root
    }
}
