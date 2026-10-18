import Caelestia.Config
import QtQuick
import Quickshell
import qs.components
import qs.modules.bar as Bar
import qs.modules.bar.popouts as BarPopouts
import qs.modules.dashboard as Dashboard
import qs.modules.launcher as Launcher
import qs.modules.notifications as Notifications
import qs.modules.osd as Osd
import qs.modules.quickpanel as Quickpanel
import qs.modules.session as Session
import qs.modules.sidebar as Sidebar
import qs.modules.utilities as Utilities
import qs.modules.utilities.toasts as Toasts

Item {
    id: root

    required property ShellScreen screen
    required property ScreenState screenState
    required property Bar.BarWrapper bar
    required property real borderThickness
    readonly property alias osd: osd
    readonly property alias osdWrapper: osdWrapper
    readonly property alias notifications: notifications
    readonly property alias session: session
    readonly property alias sessionWrapper: sessionWrapper
    readonly property alias launcher: launcher
    readonly property alias dashboard: dashboard
    readonly property alias dashboardLyrics: dashboardLyrics
    readonly property alias popouts: popoutsWrapper.content
    readonly property alias popoutsWrapper: popoutsWrapper
    readonly property alias utilities: utilities
    readonly property alias toasts: toasts
    readonly property alias sidebar: sidebar
    readonly property alias quickpanel: quickpanel

    anchors.fill: parent
    anchors.margins: borderThickness
    anchors.leftMargin: bar.onRight ? 0 : bar.implicitWidth
    anchors.rightMargin: bar.onRight ? bar.implicitWidth : 0

    Item {
        id: osdWrapper

        anchors.verticalCenter: parent.verticalCenter
        anchors.left: root.bar.onRight ? parent.left : undefined
        anchors.right: root.bar.onRight ? undefined : parent.right
        anchors.leftMargin: 0
        anchors.rightMargin: root.bar.onRight ? 0 : sessionWrapper.anchors.rightMargin + session.width * (1 - session.offsetScale)
        clip: sidebar.visible || session.visible
        implicitWidth: osd.implicitWidth * (1 - osd.offsetScale)
        implicitHeight: osd.implicitHeight

        Osd.Wrapper {
            id: osd

            screen: root.screen
            screenState: root.screenState
            sidebarOrSessionVisible: sidebar.visible || session.visible
            onRight: !root.bar.onRight
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: root.bar.onRight ? parent.left : undefined
            anchors.right: root.bar.onRight ? undefined : parent.right
        }

    }

    Notifications.Wrapper {
        id: notifications

        screenState: root.screenState
        sidebarPanel: sidebar
        osdPanel: osdWrapper
        sessionPanel: sessionWrapper
        utilitiesPanel: utilities
        anchors.top: parent.top
        anchors.right: parent.right
    }

    Item {
        id: sessionWrapper

        anchors.verticalCenter: parent.verticalCenter
        anchors.right: parent.right
        anchors.rightMargin: sidebar.width * (1 - sidebar.offsetScale)
        clip: sidebar.visible
        implicitWidth: session.implicitWidth * (1 - session.offsetScale)
        implicitHeight: session.implicitHeight

        Session.Wrapper {
            id: session

            screenState: root.screenState
            sidebarVisible: sidebar.visible
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
        }

    }

    Launcher.Wrapper {
        id: launcher

        screen: root.screen
        screenState: root.screenState
        panels: root
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
    }

    Dashboard.Wrapper {
        id: dashboard

        screenState: root.screenState
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: -sidebar.width * (1 - sidebar.offsetScale) / 2
        anchors.top: parent.top
    }

    Quickpanel.Wrapper {
        id: quickpanel

        screenState: root.screenState
        anchors.left: parent.left
        anchors.bottom: parent.bottom
    }

    Dashboard.LyricsDrawer {
        id: dashboardLyrics

        screen: root.screen
        screenState: root.screenState
        dashboard: dashboard
    }

    BarPopouts.ClipWrapper {
        id: popoutsWrapper

        screen: root.screen
        borderThickness: root.borderThickness
        onRight: root.bar.onRight
    }

    Utilities.Wrapper {
        id: utilities

        screen: root.screen
        screenState: root.screenState
        sidebar: sidebar
        popouts: popoutsWrapper.content
        anchors.bottom: parent.bottom
        anchors.right: parent.right
    }

    Toasts.Toasts {
        id: toasts

        anchors.bottom: sidebar.visible ? parent.bottom : utilities.top
        anchors.right: sidebar.left
        anchors.margins: Tokens.padding.medium
    }

    Sidebar.Wrapper {
        id: sidebar

        screenState: root.screenState
        anchors.top: notifications.bottom
        anchors.bottom: utilities.top
        anchors.right: parent.right
        anchors.topMargin: -notifications.anchors.topMargin
    }

}
