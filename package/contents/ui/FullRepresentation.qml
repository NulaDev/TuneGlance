import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents3
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.mpris as Mpris

Item {
    id: full

    readonly property var cfg: Plasmoid.configuration
    readonly property real margin: Kirigami.Units.largeSpacing
    readonly property int dur: Kirigami.Units.longDuration

    Layout.minimumWidth: cfg.fullMinWidth
    Layout.preferredWidth: cfg.fullMaxWidth
    Layout.maximumWidth: cfg.fullMaxWidth
    Layout.minimumHeight: content.implicitHeight + margin * 2
    Layout.preferredHeight: content.implicitHeight + margin * 2
    Layout.maximumHeight: content.implicitHeight + margin * 2

    readonly property string line1: root.lineText(1, cfg.fullTitlePos, cfg.fullArtistPos, cfg.fullAlbumPos, cfg.fullHideAlbumSingles)
    readonly property string line2: root.lineText(2, cfg.fullTitlePos, cfg.fullArtistPos, cfg.fullAlbumPos, cfg.fullHideAlbumSingles)
    readonly property int textAlign: cfg.fullTextAlign === 0 ? Qt.AlignLeft : cfg.fullTextAlign === 2 ? Qt.AlignRight : Qt.AlignHCenter
    readonly property color accent: cover.colorsReady ? cover.highlightColor : Kirigami.Theme.highlightColor

    // ───────────── open animation (staggered fade + slide + scale) ─────────────
    function playOpen() {
        if (dur <= 0) return;
        openAnim.restart();
    }
    Connections {
        target: root
        function onExpandedChanged() { if (root.expanded) full.playOpen() }
    }
    Component.onCompleted: if (root.expanded) playOpen()

    ParallelAnimation {
        id: openAnim
        SequentialAnimation {
            PropertyAction { target: coverBox; property: "scale"; value: 0.88 }
            NumberAnimation { target: coverBox; property: "scale"; to: 1; duration: full.dur * 2.2; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
        }
        Reveal { item: selectorRow; slide: selectorT; delay: 0 }
        Reveal { item: coverBox; slide: coverT; delay: 0; fromY: Kirigami.Units.gridUnit * 0.4 }
        Reveal { item: textAbove; slide: textAbove.slide; delay: full.dur * 0.35 }
        Reveal { item: progressBox; slide: progressT; delay: full.dur * 0.5 }
        Reveal { item: textBelow; slide: textBelow.slide; delay: full.dur * 0.6 }
        Reveal { item: controlsRow; slide: controlsT; delay: full.dur * 0.75 }
        Reveal { item: volumeRow; slide: volumeT; delay: full.dur * 0.9 }
        Reveal { item: emptyState; slide: emptyT; delay: 0 }
    }

    // ───────────── optional blurred album background ─────────────
    Item {
        id: coverBg
        anchors.fill: parent
        anchors.margins: -full.margin
        visible: cfg.fullCoverBackground && root.hasPlayer && root.artUrl !== ""
        opacity: visible ? 0.55 : 0
        Behavior on opacity { NumberAnimation { duration: full.dur * 3 } }
        Image {
            id: bgImg
            anchors.fill: parent
            source: coverBg.visible ? root.artUrl : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize: Qt.size(256, 256)
            visible: false
        }
        MultiEffect {
            anchors.fill: parent
            source: bgImg
            blurEnabled: true
            blur: 1.0
            blurMax: 64
            saturation: 0.15
            brightness: -0.1
        }
    }

    // ───────────── content ─────────────
    ColumnLayout {
        id: content
        anchors.fill: parent
        anchors.margins: full.margin
        spacing: Kirigami.Units.largeSpacing

        // player selector
        Flow {
            id: selectorRow
            transform: Translate { id: selectorT }
            visible: root.hasPlayer && cfg.fullShowPlayerSelector && selRep.count > 1
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignHCenter
            spacing: Kirigami.Units.smallSpacing
            Repeater {
                id: selRep
                model: root.mprisModel
                delegate: ControlButton {
                    iconName: (model.iconName || "") !== "" ? model.iconName
                             : index === 0 ? "emblem-favorite" : "view-media-track"
                    iconSize: Kirigami.Units.iconSizes.smallMedium
                    checked: index === root.mprisModel.currentIndex
                    onClicked: root.mprisModel.currentIndex = index
                    toolTip: index === 0 ? i18n("Choose player automatically") : (model.identity || model.display || "")
                }
            }
        }

        // empty state
        ColumnLayout {
            id: emptyState
            transform: Translate { id: emptyT }
            visible: !root.hasPlayer
            Layout.fillWidth: true
            Layout.topMargin: Kirigami.Units.gridUnit
            Layout.bottomMargin: Kirigami.Units.gridUnit
            spacing: Kirigami.Units.largeSpacing
            Kirigami.Icon {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: Kirigami.Units.iconSizes.huge
                Layout.preferredHeight: Kirigami.Units.iconSizes.huge
                source: cfg.panelIcon
                opacity: 0.6
            }
            PlasmaComponents3.Label {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: cfg.noMediaText !== "" ? cfg.noMediaText : i18n("No media found")
                font: root.textFont
                opacity: 0.8
            }
        }

        // album cover
        Item {
            id: coverBox
            transform: Translate { id: coverT }
            visible: root.hasPlayer && cfg.fullShowCover
            Layout.fillWidth: true
            Layout.preferredHeight: full.width - full.margin * 2
            CoverArt {
                id: cover
                anchors.fill: parent
                source: root.artUrlHi
                fallbackSources: root.artCandidates
                logLoads: true
                radius: cfg.fullRoundCover ? cfg.fullCoverRadius : 0
                placeholder: cfg.fullPlaceholder
                fallbackIcon: root.playerIcon !== "" ? root.playerIcon : "view-media-track"
                textureSize: 0

                // tilt down a little while paused
                opacity: root.isPlaying ? 1 : 0.8
                Behavior on opacity { NumberAnimation { duration: full.dur * 2 } }
            }
            HoverHandler { id: coverHover; cursorShape: root.canRaise ? Qt.PointingHandCursor : Qt.ArrowCursor }
            TapHandler { onTapped: root.raise() }
            QQC2.ToolTip {
                visible: !cfg.fullHideCoverTooltip && coverHover.hovered && (root.album !== "" || root.playerIdentity !== "")
                delay: Kirigami.Units.toolTipDelay
                text: [root.album, root.artist, root.canRaise ? i18n("Click to open %1", root.playerIdentity) : ""]
                      .filter(s => s !== "").join("\n")
            }
        }

        TextBlock { id: textAbove; Layout.fillWidth: true; visible: root.hasPlayer && cfg.fullShowText && cfg.fullTextPos === 0; line1: full.line1; line2: full.line2; textAlign: full.textAlign; playing: root.isPlaying; speed: cfg.fullScrollSpeed; baseFont: root.textFont; trackKey: root.track + root.artist }

        // progress
        ColumnLayout {
            id: progressBox
            transform: Translate { id: progressT }
            visible: root.hasPlayer && cfg.fullShowProgress
            Layout.fillWidth: true
            spacing: 0
            SeekBar {
                id: seek
                Layout.fillWidth: true
                value: root.progress
                interactive: root.canSeek
                fillColor: full.accent
                onReleased: v => root.seek(v * root.lengthUs)
            }
            RowLayout {
                Layout.fillWidth: true
                PlasmaComponents3.Label {
                    text: root.formatTime((seek.dragging ? seek.dragValue : root.progress) * root.lengthUs)
                    font: Kirigami.Theme.smallFont
                    opacity: 0.7
                }
                Item { Layout.fillWidth: true }
                PlasmaComponents3.Label {
                    text: root.lengthUs > 0 ? "-" + root.formatTime(root.lengthUs - (seek.dragging ? seek.dragValue * root.lengthUs : root.positionUs)) : ""
                    font: Kirigami.Theme.smallFont
                    opacity: 0.7
                }
            }
        }

        TextBlock { id: textBelow; Layout.fillWidth: true; visible: root.hasPlayer && cfg.fullShowText && cfg.fullTextPos === 1; line1: full.line1; line2: full.line2; textAlign: full.textAlign; playing: root.isPlaying; speed: cfg.fullScrollSpeed; baseFont: root.textFont; trackKey: root.track + root.artist }

        // controls
        RowLayout {
            id: controlsRow
            transform: Translate { id: controlsT }
            visible: root.hasPlayer && (cfg.fullShowPlayback || cfg.fullShowShuffle || cfg.fullShowLoop)
            Layout.fillWidth: cfg.fullFillControls
            Layout.alignment: Qt.AlignHCenter
            spacing: cfg.fullFillControls ? 0 : Kirigami.Units.largeSpacing

            ControlButton {
                visible: cfg.fullShowShuffle
                iconName: "media-playlist-shuffle"
                iconSize: Kirigami.Units.iconSizes.smallMedium
                checked: root.shuffleOn
                enabled: root.shuffleAvailable
                toolTip: root.shuffleOn ? i18n("Shuffle: on") : i18n("Shuffle: off")
                onClicked: root.toggleShuffle()
            }
            Item { Layout.fillWidth: true; visible: cfg.fullFillControls && cfg.fullShowShuffle }
            ControlButton {
                visible: cfg.fullShowPlayback
                iconName: "media-skip-backward"
                iconSize: Kirigami.Units.iconSizes.medium
                enabled: root.canGoPrevious
                onClicked: root.previous()
            }
            Item { Layout.fillWidth: true; visible: cfg.fullFillControls && cfg.fullShowPlayback }
            ControlButton {
                visible: cfg.fullShowPlayback
                iconName: root.isPlaying ? "media-playback-pause" : "media-playback-start"
                iconSize: Kirigami.Units.iconSizes.medium
                padding: Kirigami.Units.largeSpacing
                filled: true
                enabled: root.canPlayPause
                onClicked: root.togglePlay()
            }
            Item { Layout.fillWidth: true; visible: cfg.fullFillControls && cfg.fullShowPlayback }
            ControlButton {
                visible: cfg.fullShowPlayback
                iconName: "media-skip-forward"
                iconSize: Kirigami.Units.iconSizes.medium
                enabled: root.canGoNext
                onClicked: root.next()
            }
            Item { Layout.fillWidth: true; visible: cfg.fullFillControls && cfg.fullShowLoop }
            ControlButton {
                visible: cfg.fullShowLoop
                iconName: root.loopStatus === Mpris.LoopStatus.Track ? "media-repeat-single" : "media-repeat-all"
                iconSize: Kirigami.Units.iconSizes.smallMedium
                checked: root.loopStatus === Mpris.LoopStatus.Playlist || root.loopStatus === Mpris.LoopStatus.Track
                toolTip: root.loopStatus === Mpris.LoopStatus.Track ? i18n("Repeat: track")
                       : root.loopStatus === Mpris.LoopStatus.Playlist ? i18n("Repeat: playlist") : i18n("Repeat: off")
                enabled: root.loopAvailable
                onClicked: root.cycleLoop()
            }
        }

        // volume
        RowLayout {
            id: volumeRow
            transform: Translate { id: volumeT }
            visible: root.hasPlayer && cfg.fullShowVolume
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing
            ControlButton {
                iconName: root.isMuted || root.shownVolume <= 0.001 ? "audio-volume-muted"
                        : root.shownVolume < 0.34 ? "audio-volume-low"
                        : root.shownVolume < 0.67 ? "audio-volume-medium" : "audio-volume-high"
                iconSize: Kirigami.Units.iconSizes.small
                toolTip: root.isMuted ? i18n("Unmute") : i18n("Mute")
                onClicked: root.toggleMute()
            }
            SeekBar {
                id: vol
                Layout.fillWidth: true
                value: root.shownVolume
                glideDuration: Kirigami.Units.shortDuration
                fillColor: Kirigami.Theme.highlightColor
                onMoved: v => root.setVolume(v)
                onWheelSteps: s => root.changeVolume(s)
            }
            PlasmaComponents3.Label {
                Layout.minimumWidth: Kirigami.Units.gridUnit * 2
                horizontalAlignment: Text.AlignRight
                text: Math.round((vol.dragging ? vol.dragValue : root.shownVolume) * 100) + "%"
                font: Kirigami.Theme.smallFont
                opacity: 0.7
            }
        }
    }
}
