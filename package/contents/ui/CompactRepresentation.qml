import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

Item {
    id: compact

    readonly property var cfg: Plasmoid.configuration
    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property real thickness: vertical ? width : height
    readonly property bool editMode: Plasmoid.containment && Plasmoid.containment.corona ? Plasmoid.containment.corona.editMode : false
    readonly property bool shown: root.hasPlayer || cfg.showWhenNoMedia || editMode
    readonly property real pad: Kirigami.Units.smallSpacing

    // ── Live values, plus a snapshot of the last song so the widget can animate out
    //    with its content intact when the player closes (reverse of the pop-in). ──
    readonly property string liveLine1: root.lineText(1, cfg.panelTitlePos, cfg.panelArtistPos, cfg.panelAlbumPos, cfg.panelHideAlbumSingles)
    readonly property string liveLine2: root.lineText(2, cfg.panelTitlePos, cfg.panelArtistPos, cfg.panelAlbumPos, cfg.panelHideAlbumSingles)
    property string lastLine1: ""
    property string lastLine2: ""
    property string lastArt: ""
    property real lastProgress: 0
    property bool hadPlayer: false
    function snapshot() {
        if (!root.hasPlayer) return;
        lastLine1 = liveLine1; lastLine2 = liveLine2; lastArt = root.artUrl;
        lastProgress = root.progress; hadPlayer = true;
    }
    onLiveLine1Changed: snapshot()
    onLiveLine2Changed: snapshot()
    Connections {
        target: root
        function onHasPlayerChanged() { compact.snapshot() }
        function onArtUrlChanged() { compact.snapshot() }
        function onProgressChanged() { if (root.hasPlayer) compact.lastProgress = root.progress }
    }
    Component.onCompleted: snapshot()

    // true while a song is loaded, and also while the widget is closing after the player went away
    readonly property bool showPlayerUi: root.hasPlayer || (!shown && hadPlayer)
    readonly property real shownProgress: root.hasPlayer ? root.progress : lastProgress

    readonly property string line1: root.hasPlayer ? liveLine1 : showPlayerUi ? lastLine1 : cfg.noMediaText
    readonly property string line2: root.hasPlayer ? liveLine2 : showPlayerUi ? lastLine2 : ""
    readonly property bool twoLines: line1 !== "" && line2 !== ""
    readonly property bool textVisible: cfg.panelShowText && !vertical && (line1 !== "" || line2 !== "")

    readonly property real iconPx: Math.max(8, Math.round(thickness * cfg.panelIconSize / 100))
    readonly property real ctlBox: Math.max(10, Math.round(thickness * cfg.panelControlsSize / 100))
    readonly property real ctlIcon: Math.round(ctlBox * 0.62)

    readonly property font baseFont: root.textFont
    readonly property real lineFontPx: twoLines ? Math.max(8, Math.min(Kirigami.Theme.defaultFont.pixelSize > 0 ? Kirigami.Theme.defaultFont.pixelSize : 13, thickness * 0.34))
                                                : -1
    readonly property font font1: twoLines ? Qt.font({ family: baseFont.family, pixelSize: lineFontPx, weight: Font.DemiBold, italic: baseFont.italic })
                                           : baseFont
    readonly property font font2: Qt.font({ family: baseFont.family, pixelSize: lineFontPx > 0 ? lineFontPx : 12, weight: baseFont.weight, italic: baseFont.italic })

    readonly property int textAlign: cfg.panelTextAlign === 1 ? Qt.AlignHCenter : cfg.panelTextAlign === 2 ? Qt.AlignRight : Qt.AlignLeft

    readonly property bool useCoverColors: cfg.panelBgCoverColors && cover.colorsReady && showPlayerUi
    readonly property color accent: useCoverColors ? cover.highlightColor : Kirigami.Theme.highlightColor

    // When hidden we collapse to 1 px: the Plasma 6 panel keeps hidden widgets in the layout,
    // and a size of 0 is treated as "no size given" (giving an empty default-sized box).
    readonly property real collapsed: 1
    readonly property real contentW: shown ? row.implicitWidth + pad * 2 : collapsed
    readonly property real contentH: shown ? row.implicitHeight + pad * 2 : collapsed

    Layout.fillWidth: !vertical && cfg.panelFillSpace && shown
    Layout.minimumWidth: vertical ? -1 : animW
    Layout.preferredWidth: vertical ? -1 : animW
    Layout.maximumWidth: vertical || shown ? Number.POSITIVE_INFINITY : collapsed
    Layout.minimumHeight: vertical ? animH : -1
    Layout.preferredHeight: vertical ? animH : -1
    Layout.maximumHeight: !vertical || shown ? Number.POSITIVE_INFINITY : collapsed

    // smoothly resize in the panel when the text changes
    property real animW: contentW
    property real animH: contentH
    readonly property int popDuration: Kirigami.Units.longDuration * 2
    Behavior on animW { NumberAnimation { duration: compact.popDuration; easing.type: compact.shown ? Easing.OutCubic : Easing.InOutCubic } }
    Behavior on animH { NumberAnimation { duration: compact.popDuration; easing.type: compact.shown ? Easing.OutCubic : Easing.InOutCubic } }

    opacity: shown ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: compact.popDuration; easing.type: Easing.InOutQuad } }
    clip: true

    // ── background: album colours + progress ──
    Rectangle {
        id: bg
        anchors.fill: parent
        anchors.topMargin: compact.vertical ? 0 : Math.round(compact.pad / 2)
        anchors.bottomMargin: anchors.topMargin
        anchors.leftMargin: compact.vertical ? Math.round(compact.pad / 2) : 0
        anchors.rightMargin: anchors.leftMargin
        radius: cfg.panelBgRadius
        color: compact.useCoverColors ? Qt.alpha(cover.dominantColor, 0.28)
             : hover.hovered ? Qt.alpha(Kirigami.Theme.textColor, 0.06) : "transparent"
        Behavior on color { ColorAnimation { duration: Kirigami.Units.longDuration * 3 } }

        Rectangle {
            id: progressFill
            visible: cfg.panelBgProgress && compact.showPlayerUi && (root.lengthUs > 0 || !root.hasPlayer)
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            width: compact.vertical ? parent.width : Math.max(radius * 2, parent.width * compact.shownProgress)
            height: compact.vertical ? Math.max(radius * 2, parent.height * compact.shownProgress) : parent.height
            radius: bg.radius
            color: Qt.alpha(compact.accent, 0.32)
            Behavior on width { NumberAnimation { duration: 1000; easing.type: Easing.Linear } }
            Behavior on height { NumberAnimation { duration: 1000; easing.type: Easing.Linear } }
            Behavior on color { ColorAnimation { duration: Kirigami.Units.longDuration * 3 } }
        }
    }

    // ── mouse: click to open, middle-click play/pause, wheel volume ──
    MouseArea {
        id: mouse
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        Accessible.role: Accessible.Button
        Accessible.name: root.toolTipMainText
        property real wheelAcc: 0
        property bool wasExpanded: false
        onPressed: mouse => { wasExpanded = root.expanded }
        onClicked: mouse => {
            if (mouse.button === Qt.MiddleButton) root.togglePlay();
            else root.expanded = !wasExpanded;
        }
        onWheel: wheel => {
            const d = wheel.angleDelta.y !== 0 ? wheel.angleDelta.y : wheel.angleDelta.x;
            wheelAcc += d;
            while (wheelAcc >= 120) { root.changeVolume(1); wheelAcc -= 120 }
            while (wheelAcc <= -120) { root.changeVolume(-1); wheelAcc += 120 }
        }
    }
    HoverHandler { id: hover; onHoveredChanged: if (hovered) root.refreshStream() }

    GridLayout {
        id: row
        x: compact.pad
        y: compact.pad
        width: compact.vertical ? compact.width - compact.pad * 2 : Math.max(compact.width - compact.pad * 2, implicitWidth)
        height: compact.vertical ? Math.max(compact.height - compact.pad * 2, implicitHeight) : compact.height - compact.pad * 2
        scale: compact.shown ? 1 : 0.85
        transformOrigin: compact.vertical ? Item.Top : Item.Left
        Behavior on scale { NumberAnimation { duration: compact.popDuration; easing.type: compact.shown ? Easing.OutBack : Easing.InCubic } }
        flow: compact.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
        rows: compact.vertical ? -1 : 1
        columns: compact.vertical ? 1 : -1
        rowSpacing: compact.pad
        columnSpacing: compact.pad

        CoverArt {
            id: cover
            visible: cfg.panelShowIcon && (hasArt || showFallback)
            Layout.preferredWidth: compact.iconPx
            Layout.preferredHeight: compact.iconPx
            Layout.alignment: Qt.AlignCenter
            source: !cfg.panelUseCover ? "" : root.hasPlayer ? root.artUrl : compact.showPlayerUi ? compact.lastArt : ""
            radius: cfg.panelCoverRadius
            fallbackIcon: cfg.panelIcon
            showFallback: !cfg.panelUseCover || cfg.panelCoverFallback || !compact.showPlayerUi
            textureSize: 256

        }

        ColumnLayout {
            id: textCol
            visible: compact.textVisible
            spacing: 0
            Layout.alignment: Qt.AlignVCenter
            Layout.fillWidth: cfg.panelFillSpace
            readonly property real naturalWidth: Math.ceil(Math.max(l1.visible ? l1.implicitWidth : 0, l2.visible ? l2.implicitWidth : 0))
            Layout.preferredWidth: cfg.panelFitText ? Math.min(cfg.panelFitLimit, naturalWidth)
                                 : cfg.panelUseFixedWidth ? cfg.panelFixedWidth
                                 : Math.min(cfg.panelMaxWidth, naturalWidth)
            Layout.maximumWidth: cfg.panelFillSpace ? Number.POSITIVE_INFINITY : Layout.preferredWidth

            ScrollingText {
                id: l1
                Layout.fillWidth: true
                visible: text !== ""
                text: compact.line1
                font: compact.font1
                alignment: compact.textAlign
                hovered: hover.hovered
                playing: root.isPlaying
                scrollEnabled: cfg.panelScrollEnabled
                scrollMode: cfg.panelScrollMode
                pauseWhenNotPlaying: cfg.panelScrollPauseNotPlaying
                resetOnPause: cfg.panelScrollResetOnPause
                speed: cfg.panelScrollSpeed
                truncStyle: cfg.panelTruncStyle
            }
            ScrollingText {
                id: l2
                Layout.fillWidth: true
                visible: text !== ""
                text: compact.line2
                font: compact.font2
                color: Qt.alpha(Kirigami.Theme.textColor, 0.75)
                alignment: compact.textAlign
                hovered: hover.hovered
                playing: root.isPlaying
                scrollEnabled: cfg.panelScrollEnabled
                scrollMode: cfg.panelScrollMode
                pauseWhenNotPlaying: cfg.panelScrollPauseNotPlaying
                resetOnPause: cfg.panelScrollResetOnPause
                speed: cfg.panelScrollSpeed
                truncStyle: cfg.panelTruncStyle
            }
        }

        GridLayout {
            id: controls
            visible: compact.showPlayerUi && (cfg.panelShowPrev || cfg.panelShowPlayPause || cfg.panelShowNext)
            Layout.alignment: Qt.AlignCenter
            flow: compact.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
            rows: compact.vertical ? -1 : 1
            columns: compact.vertical ? 1 : -1
            rowSpacing: cfg.panelControlsSpacing ? compact.pad : 0
            columnSpacing: cfg.panelControlsSpacing ? compact.pad : 0

            ControlButton {
                visible: cfg.panelShowPrev
                iconName: "media-skip-backward"
                iconSize: compact.ctlIcon
                padding: (compact.ctlBox - compact.ctlIcon) / 2
                enabled: root.canGoPrevious
                onClicked: root.previous()
            }
            ControlButton {
                visible: cfg.panelShowPlayPause
                iconName: root.isPlaying ? "media-playback-pause" : "media-playback-start"
                iconSize: compact.ctlIcon
                padding: (compact.ctlBox - compact.ctlIcon) / 2
                enabled: root.canPlayPause
                onClicked: root.togglePlay()
            }
            ControlButton {
                visible: cfg.panelShowNext
                iconName: "media-skip-forward"
                iconSize: compact.ctlIcon
                padding: (compact.ctlBox - compact.ctlIcon) / 2
                enabled: root.canGoNext
                onClicked: root.next()
            }
        }
    }
}
