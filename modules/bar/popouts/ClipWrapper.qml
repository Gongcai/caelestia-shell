pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.components
import qs.modules.bar.popouts // Need to import this module so the Wrapper type is the same as others

Item {
    id: root

    required property ShellScreen screen
    required property real borderThickness
    required property bool onRight

    readonly property alias content: content
    property real offsetScale: content.hasCurrent ? 0 : 1

    visible: width > 0 && height > 0
    clip: true

    implicitWidth: content.implicitWidth * (1 - offsetScale)
    implicitHeight: content.implicitHeight

    anchors.left: !root.onRight && !content.isDetached ? parent.left : undefined
    anchors.right: root.onRight && !content.isDetached ? parent.right : undefined
    x: content.isDetached ? (parent.width - content.nonAnimWidth) / 2 : 0
    y: {
        if (content.isDetached)
            return (parent.height - content.nonAnimHeight) / 2;

        const off = content.currentCenter - borderThickness - content.nonAnimHeight / 2;
        const diff = parent.height - Math.floor(off + content.nonAnimHeight);
        if (diff < 0)
            return off + diff;
        return Math.max(off, 0);
    }

    Behavior on offsetScale {
        Anim {}
    }

    Wrapper {
        id: content

        screen: root.screen
        offsetScale: root.offsetScale

        anchors.verticalCenter: parent.verticalCenter
        anchors.left: !root.onRight ? parent.left : undefined
        anchors.right: root.onRight ? parent.right : undefined
        anchors.leftMargin: !root.onRight ? (-implicitWidth - 5) * root.offsetScale : 0
        anchors.rightMargin: root.onRight ? (-implicitWidth - 5) * root.offsetScale : 0
    }
}
