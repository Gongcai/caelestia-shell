pragma ComponentBehavior: Bound

import QtQuick

// Dual Kawase chain. While live, each pass re-renders on its own whenever
// its input changed, so the blur follows an animated source frame by frame.
// While not live, a pass only re-renders when it has an update scheduled and
// is pulled by the item sampling it, so every pass is scheduled together: one
// render of the final consumer then cascades through the whole chain in the
// same frame. Scheduling a pass from the previous pass' completion never
// fires, because the previous pass is never pulled unless the next one is
// already pending.
Item {
    id: root

    required property Item source
    required property size textureSize
    property bool active: true
    property bool live
    readonly property Item texture: up1

    function refresh(): void {
        if (!active)
            return;
        down1.scheduleUpdate();
        down2.scheduleUpdate();
        down3.scheduleUpdate();
        up3.scheduleUpdate();
        up2.scheduleUpdate();
        up1.scheduleUpdate();
    }

    function levelSize(level: int): size {
        const divisor = Math.pow(2, level);
        return Qt.size(Math.max(1, Math.round(textureSize.width / divisor)), Math.max(1, Math.round(textureSize.height / divisor)));
    }

    // Re-activated passes have no pending grab, so the consumer would sample
    // a stale or never-rendered texture until the next external refresh.
    onActiveChanged: refresh()

    BlurPass {
        id: down1

        input: root.source
        inputSize: root.textureSize
        textureSize: root.levelSize(1)
    }

    BlurPass {
        id: down2

        input: down1
        inputSize: down1.textureSize
        textureSize: root.levelSize(2)
    }

    BlurPass {
        id: down3

        input: down2
        inputSize: down2.textureSize
        textureSize: root.levelSize(3)
    }

    BlurPass {
        id: up3

        input: down3
        inputSize: down3.textureSize
        textureSize: root.levelSize(2)
        upsample: true
    }

    BlurPass {
        id: up2

        input: up3
        inputSize: up3.textureSize
        textureSize: root.levelSize(1)
        upsample: true
    }

    BlurPass {
        id: up1

        input: up2
        inputSize: up2.textureSize
        textureSize: root.textureSize
        upsample: true
    }

    component BlurPass: ShaderEffectSource {
        id: pass

        required property Item input
        required property size inputSize
        property bool upsample

        anchors.fill: parent
        visible: false
        sourceItem: root.active ? effect : null
        live: root.live
        hideSource: true
        smooth: true

        ShaderEffect {
            id: effect

            readonly property Item source: pass.input
            readonly property vector2d halfpixel: Qt.vector2d(0.5 / Math.max(1, pass.inputSize.width), 0.5 / Math.max(1, pass.inputSize.height))

            anchors.fill: parent
            visible: false
            fragmentShader: pass.upsample ? "qrc:/shaders/kawase_up.frag.qsb" : "qrc:/shaders/kawase_down.frag.qsb"
        }
    }
}
