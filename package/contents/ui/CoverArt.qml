import QtQuick
import QtQuick.Window
import QtQuick.Effects
import org.kde.kirigami as Kirigami

// Album art that cross-fades between tracks, with rounded corners and a fallback icon.
Item {
    id: cover

    property string source
    property var fallbackSources: []       // tried in order if `source` fails to load
    property bool logLoads: false
    property real radius: 0
    property string fallbackIcon: "view-media-track"
    property string placeholder: ""       // optional image used when there is no art
    property bool showFallback: true
    property int textureSize: 0            // 0 = load at the image's native resolution

    readonly property bool hasArt: front.status === Image.Ready && front.source.toString() !== ""
    readonly property bool showingSomething: hasArt || (showFallback && (placeholderImg.status === Image.Ready || fallback.visible))
    readonly property color dominantColor: colors.dominant
    readonly property color highlightColor: colors.highlight
    readonly property bool colorsReady: hasArt && colorsDone
    property bool colorsDone: false

    // two layers: "front" is shown, "back" loads the next cover then swaps in
    property Image front: imgA
    property Image back: imgB

    function load(src) {
        if (src === front.source.toString()) return;
        if (src !== "" && back.source.toString() === src && back.status === Image.Ready) { swap(); return; }
        back.source = src;
        if (src === "") swap();
    }
    function swap() {
        const old = front;
        front = back;
        back = old;
        front.z = 1; back.z = 0;
        fadeIn.restart();
    }
    onSourceChanged: load(source)
    Component.onCompleted: load(source)

    Item {
        id: roundMask
        anchors.fill: parent
        visible: false
        layer.enabled: true
        layer.smooth: true
        layer.textureSize: Qt.size(Math.max(1, Math.ceil(width * (Screen.devicePixelRatio || 1))), Math.max(1, Math.ceil(height * (Screen.devicePixelRatio || 1))))
        Rectangle { anchors.fill: parent; radius: cover.radius; color: "black"; antialiasing: true }
    }

    Item {
        id: stack
        anchors.fill: parent
        layer.enabled: cover.radius > 0
        layer.smooth: true
        layer.mipmap: true
        layer.textureSize: Qt.size(Math.max(1, Math.ceil(width * (Screen.devicePixelRatio || 1))), Math.max(1, Math.ceil(height * (Screen.devicePixelRatio || 1))))
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: roundMask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }

        Image {
            id: placeholderImg
            anchors.fill: parent
            visible: !cover.hasArt && cover.showFallback && status === Image.Ready
            source: cover.placeholder
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize: cover.textureSize > 0 ? Qt.size(cover.textureSize, cover.textureSize) : undefined
            mipmap: true
        }

        Image {
            id: imgA
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            sourceSize: cover.textureSize > 0 ? Qt.size(cover.textureSize, cover.textureSize) : undefined
            smooth: true
            mipmap: true
            visible: source.toString() !== "" && status === Image.Ready
            onStatusChanged: {
                if (cover.back !== imgA) return;
                if (status === Image.Ready) {
                    if (cover.logLoads) console.log("TuneGlance art loaded:", implicitWidth + "x" + implicitHeight, source);
                    cover.swap();
                } else if (status === Image.Error) {
                    const list = cover.fallbackSources;
                    const i = list.indexOf(source.toString());
                    if (cover.logLoads) console.log("TuneGlance art failed:", source);
                    if (i >= 0 && i < list.length - 1) source = list[i + 1];
                }
            }
        }
        Image {
            id: imgB
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            sourceSize: cover.textureSize > 0 ? Qt.size(cover.textureSize, cover.textureSize) : undefined
            smooth: true
            mipmap: true
            visible: source.toString() !== "" && status === Image.Ready
            onStatusChanged: {
                if (cover.back !== imgB) return;
                if (status === Image.Ready) {
                    if (cover.logLoads) console.log("TuneGlance art loaded:", implicitWidth + "x" + implicitHeight, source);
                    cover.swap();
                } else if (status === Image.Error) {
                    const list = cover.fallbackSources;
                    const i = list.indexOf(source.toString());
                    if (cover.logLoads) console.log("TuneGlance art failed:", source);
                    if (i >= 0 && i < list.length - 1) source = list[i + 1];
                }
            }
        }
    }

    Kirigami.Icon {
        id: fallback
        anchors.centerIn: parent
        width: Math.min(parent.width, parent.height) * (cover.width > Kirigami.Units.gridUnit * 4 ? 0.45 : 1)
        height: width
        source: cover.fallbackIcon
        visible: !cover.hasArt && cover.showFallback && placeholderImg.status !== Image.Ready
        opacity: cover.width > Kirigami.Units.gridUnit * 4 ? 0.5 : 1
    }

    // Fade/scale the newly shown cover in
    ParallelAnimation {
        id: fadeIn
        NumberAnimation { target: cover.front; property: "opacity"; from: 0; to: 1; duration: Kirigami.Units.longDuration * 2; easing.type: Easing.OutCubic }
        NumberAnimation { target: cover.front; property: "scale"; from: 1.06; to: 1; duration: Kirigami.Units.longDuration * 3; easing.type: Easing.OutCubic }
        onFinished: { cover.back.source = ""; colorTimer.restart() }
    }

    Kirigami.ImageColors {
        id: colors
        source: cover.front
    }
    Timer {
        id: colorTimer
        interval: 50
        onTriggered: { colors.update(); cover.colorsDone = true }
    }
    onHasArtChanged: if (!hasArt) colorsDone = false
}
