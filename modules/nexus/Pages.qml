import QtQuick
import Caelestia.Config
import qs.components
import qs.modules.nexus

Item {
    id: root

    required property NexusState nState

    property int lastPageIdx
    property int animOff
    property Item currentItem
    property var currentIncubator
    property int loadGeneration

    function loadPage(idx: int): void {
        const generation = ++loadGeneration;
        const previousIncubator = currentIncubator;
        currentIncubator = null;

        if (previousIncubator) {
            previousIncubator.onStatusChanged = null;
            if (previousIncubator.status === Component.Loading)
                previousIncubator.clear();
        }

        if (currentItem) {
            currentItem.destroy();
            currentItem = null;
        }

        const comp = PageCompRegistry.pageComps[idx] ?? PageCompRegistry.placeholderComp;
        const incubator = comp.incubateObject(container, {
            nState
        });
        currentIncubator = incubator;

        const attach = () => {
            incubator.onStatusChanged = null;
            const item = incubator.object;
            if (!item)
                return;

            if (generation !== loadGeneration || currentIncubator !== incubator) {
                item.destroy();
                return;
            }

            item.anchors.fill = container;
            currentItem = item;
            currentIncubator = null;
        };

        if (incubator.status === Component.Ready)
            attach();
        else
            incubator.onStatusChanged = status => {
                if (status === Component.Ready)
                    attach();
                else if (status === Component.Error) {
                    incubator.onStatusChanged = null;
                    if (currentIncubator === incubator)
                        currentIncubator = null;
                }
            };
    }

    Component.onDestruction: {
        loadGeneration++;
        const incubator = currentIncubator;
        currentIncubator = null;
        if (incubator) {
            incubator.onStatusChanged = null;
            if (incubator.status === Component.Loading)
                incubator.clear();
        }
        currentItem = null;
    }

    Item {
        id: container

        objectName: "PageContainer"
        anchors.fill: parent
        layer.enabled: opacity < 1
        Component.onCompleted: root.loadPage(root.nState.currentPageIdx)
    }

    Connections {
        function onCurrentPageIdxChanged(): void {
            switchAnim.complete();
            root.animOff = root.Tokens.padding.extraLarge * (root.nState.currentPageIdx > root.lastPageIdx ? 1 : -1);
            switchAnim.start();
            root.lastPageIdx = root.nState.currentPageIdx;
        }

        target: root.nState
    }

    SequentialAnimation {
        id: switchAnim

        Anim {
            target: container
            property: "opacity"
            to: 0
            type: Anim.DefaultEffects
        }
        ScriptAction {
            script: root.loadPage(root.nState.currentPageIdx)
        }
        PropertyAction {
            target: container.anchors
            property: "topMargin"
            value: root.animOff
        }
        PropertyAction {
            target: container.anchors
            property: "bottomMargin"
            value: -root.animOff
        }
        ParallelAnimation {
            Anim {
                target: container
                property: "opacity"
                from: 0
                to: 1
                type: Anim.SlowEffects
            }
            Anim {
                target: container.anchors
                properties: "topMargin,bottomMargin"
                to: 0
                type: Anim.SlowEffects
            }
        }
    }
}
