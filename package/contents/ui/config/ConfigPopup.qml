import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Dialogs as Dialogs
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import "search.js" as Search

KCM.SimpleKCM {
    id: page

    // ── settings search ──
    property string query: ""
    readonly property string pageKey: "popup"
    readonly property string q: Search.norm(query).trim()
    function hit(section, text) { return q === "" || Search.norm(section).indexOf(q) >= 0 || Search.norm(text).indexOf(q) >= 0 }
    function sectionHit(section) { return q === "" || Search.sectionCount(pageKey, section, q) > 0 }
    readonly property int totalHits: q === "" ? -1 : Search.pageCount(pageKey, q)
    readonly property string otherPagesText: q === "" ? "" : Search.otherPages(pageKey, q, i18n("Also found on: %1"), i18n("Nothing on the other pages either."))
    onQueryChanged: Search.state.query = query

    header: QQC2.Control {
        padding: Kirigami.Units.largeSpacing
        bottomPadding: Kirigami.Units.smallSpacing
        contentItem: ColumnLayout {
            spacing: Kirigami.Units.smallSpacing
            Kirigami.SearchField {
                id: searchField
                Layout.fillWidth: true
                placeholderText: i18n("Search settings…")
                onTextChanged: page.query = text
                Component.onCompleted: {
                    if (Search.state.query !== "") text = Search.state.query;
                    forceActiveFocus();
                }
            }
            QQC2.Label {
                Layout.fillWidth: true
                visible: page.q !== "" && page.totalHits > 0 && page.otherPagesText.indexOf(":") > 0
                text: page.otherPagesText
                font: Kirigami.Theme.smallFont
                opacity: 0.7
                elide: Text.ElideRight
            }
        }
    }





    property bool cfg_fullShowCover
    property bool cfg_fullShowText
    property bool cfg_fullShowProgress
    property bool cfg_fullShowPlayback
    property bool cfg_fullShowShuffle
    property bool cfg_fullShowLoop
    property bool cfg_fullShowVolume
    property bool cfg_fullShowPlayerSelector
    property int cfg_fullMinWidth
    property int cfg_fullMaxWidth
    property bool cfg_onlineArtwork
    property bool cfg_fullRoundCover
    property int cfg_fullCoverRadius
    property string cfg_fullPlaceholder
    property bool cfg_fullHideCoverTooltip
    property bool cfg_fullCoverBackground
    property int cfg_fullTextPos
    property int cfg_fullTextAlign
    property int cfg_fullTitlePos
    property int cfg_fullArtistPos
    property int cfg_fullAlbumPos
    property bool cfg_fullHideAlbumSingles
    property int cfg_fullScrollSpeed
    property bool cfg_fullFillControls
    property int cfg_fullBackground

    Dialogs.FileDialog {
        id: fileDialog
        title: i18n("Choose an image for songs without a cover")
        nameFilters: [i18n("Images (*.png *.jpg *.jpeg *.webp *.svg *.bmp)")]
        onAccepted: cfg_fullPlaceholder = selectedFile.toString()
    }

    Kirigami.FormLayout {
        Kirigami.Separator { visible: page.sectionHit("What to show"); Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("What to show") }
        RowLayout { visible: page.hit("What to show", "Album cover")
            Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Album cover"); checked: cfg_fullShowCover; onToggled: cfg_fullShowCover = checked }
        }
        RowLayout { visible: page.hit("What to show", "Song text")
            Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Song text"); checked: cfg_fullShowText; onToggled: cfg_fullShowText = checked }
        }
        RowLayout { visible: page.hit("What to show", "Progress bar seek")
            Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Progress bar"); checked: cfg_fullShowProgress; onToggled: cfg_fullShowProgress = checked }
        }
        RowLayout { visible: page.hit("What to show", "Previous / play / next buttons playback controls")
            Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Previous / play / next buttons"); checked: cfg_fullShowPlayback; onToggled: cfg_fullShowPlayback = checked }
        }
        RowLayout { visible: page.hit("What to show", "Shuffle button")
            Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Shuffle button"); checked: cfg_fullShowShuffle; onToggled: cfg_fullShowShuffle = checked }
        }
        RowLayout { visible: page.hit("What to show", "Repeat button loop")
            Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Repeat button"); checked: cfg_fullShowLoop; onToggled: cfg_fullShowLoop = checked }
        }
        RowLayout { visible: page.hit("What to show", "Volume slider volume control")
            Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Volume slider"); checked: cfg_fullShowVolume; onToggled: cfg_fullShowVolume = checked }
        }
        RowLayout { visible: page.hit("What to show", "Player switcher A row of player icons at the top to switch between running players. media player selector")
            Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Player switcher"); checked: cfg_fullShowPlayerSelector; onToggled: cfg_fullShowPlayerSelector = checked }
            Kirigami.ContextualHelpButton { toolTipText: i18n("A row of player icons at the top to switch between running players.") }
        }
        Kirigami.Separator { visible: page.sectionHit("Size"); Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Size") }
        RowLayout { visible: page.hit("Size", "Minimum width: resizable")
            Kirigami.FormData.label: i18n("Minimum width:")
            QQC2.SpinBox { from: 180; to: 1000; value: cfg_fullMinWidth; onValueModified: cfg_fullMinWidth = value
                textFromValue: (v, l) => v + " px"; valueFromText: (t, l) => parseInt(t) }
        }
        RowLayout { visible: page.hit("Size", "Maximum width: resizable")
            Kirigami.FormData.label: i18n("Maximum width:")
            QQC2.SpinBox { from: 180; to: 1000; value: cfg_fullMaxWidth; onValueModified: cfg_fullMaxWidth = value
                textFromValue: (v, l) => v + " px"; valueFromText: (t, l) => parseInt(t) }
        }
        Kirigami.Separator { visible: page.sectionHit("Album cover"); Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Album cover") }
        RowLayout { visible: page.hit("Album cover", "High-resolution artwork Some players only send a small thumbnail. When on, the same song is looked up in Apple's iTunes catalogue (title and artist are sent to itunes.apple.com) and its 1200 × 1200 cover is shown. Falls back to the player's image if nothing matches. quality online")
            Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("High-resolution artwork"); checked: cfg_onlineArtwork; onToggled: cfg_onlineArtwork = checked }
            Kirigami.ContextualHelpButton { toolTipText: i18n("Some players only send a small thumbnail. When on, the same song is looked up in Apple's iTunes catalogue (title and artist are sent to itunes.apple.com) and its 1200 × 1200 cover is shown. Falls back to the player's image if nothing matches.") }
        }
        RowLayout { visible: page.hit("Album cover", "Rounded corners round album cover")
            Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Rounded corners"); checked: cfg_fullRoundCover; onToggled: cfg_fullRoundCover = checked }
        }
        RowLayout { visible: page.hit("Album cover", "Corner radius: album cover radius")
            enabled: cfg_fullRoundCover; Kirigami.FormData.label: i18n("Corner radius:")
            ConfigSlider { from: 0; to: 40; stepSize: 1; suffix: " px"; value: cfg_fullCoverRadius; onPicked: v => cfg_fullCoverRadius = v }
        }
        RowLayout { visible: page.hit("Album cover", "Image when there is no cover placeholder")
            Kirigami.FormData.label: i18n("Image when there is no cover:")
            QQC2.Button {
                icon.name: "document-open"
                text: cfg_fullPlaceholder !== "" ? cfg_fullPlaceholder.split("/").pop() : i18n("Choose…")
                onClicked: fileDialog.open()
            }
            QQC2.Button {
                visible: cfg_fullPlaceholder !== ""
                icon.name: "edit-clear"
                onClicked: cfg_fullPlaceholder = ""
                QQC2.ToolTip.visible: hovered
                QQC2.ToolTip.text: i18n("Use the player icon instead")
            }
        }
        RowLayout { visible: page.hit("Album cover", "Album name tooltip on hover album art tooltip")
            Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Album name tooltip on hover"); checked: !cfg_fullHideCoverTooltip; onToggled: cfg_fullHideCoverTooltip = !checked }
        }
        RowLayout { visible: page.hit("Album cover", "Blurred cover as popup background use album cover as background")
            Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Blurred cover as popup background"); checked: cfg_fullCoverBackground; onToggled: cfg_fullCoverBackground = checked }
        }
        Kirigami.Separator { visible: page.sectionHit("Song text"); Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Song text") }
        RowLayout { visible: page.hit("Song text", "Position: Above the progress bar Below the progress bar song text position")
            enabled: cfg_fullShowText; Kirigami.FormData.label: i18n("Position:")
            ChoiceGroup { options: [i18n("Above the progress bar"), i18n("Below the progress bar")]; value: cfg_fullTextPos; onPicked: v => cfg_fullTextPos = v }
        }
        RowLayout { visible: page.hit("Song text", "Alignment: Left Center Right song text alignment")
            enabled: cfg_fullShowText; Kirigami.FormData.label: i18n("Alignment:")
            ChoiceGroup { options: [i18n("Left"), i18n("Center"), i18n("Right")]; value: cfg_fullTextAlign; onPicked: v => cfg_fullTextAlign = v }
        }
        RowLayout { visible: page.hit("Song text", "Title: Hidden First line Second line song title position")
            enabled: cfg_fullShowText; Kirigami.FormData.label: i18n("Title:")
            ChoiceGroup { options: [i18n("Hidden"), i18n("First line"), i18n("Second line")]; value: cfg_fullTitlePos; onPicked: v => cfg_fullTitlePos = v }
        }
        RowLayout { visible: page.hit("Song text", "Artist: Hidden First line Second line artists position")
            enabled: cfg_fullShowText; Kirigami.FormData.label: i18n("Artist:")
            ChoiceGroup { options: [i18n("Hidden"), i18n("First line"), i18n("Second line")]; value: cfg_fullArtistPos; onPicked: v => cfg_fullArtistPos = v }
        }
        RowLayout { visible: page.hit("Song text", "Album: Hidden First line Second line album title position")
            enabled: cfg_fullShowText; Kirigami.FormData.label: i18n("Album:")
            ChoiceGroup { options: [i18n("Hidden"), i18n("First line"), i18n("Second line")]; value: cfg_fullAlbumPos; onPicked: v => cfg_fullAlbumPos = v }
        }
        RowLayout { visible: page.hit("Song text", "Hide the album name for singles Hides the album when it has the same name as the song.")
            enabled: cfg_fullShowText; Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Hide the album name for singles"); checked: cfg_fullHideAlbumSingles; onToggled: cfg_fullHideAlbumSingles = checked }
            Kirigami.ContextualHelpButton { toolTipText: i18n("Hides the album when it has the same name as the song.") }
        }
        RowLayout { visible: page.hit("Song text", "Scrolling speed: text scrolling")
            enabled: cfg_fullShowText; Kirigami.FormData.label: i18n("Scrolling speed:")
            ConfigSlider { from: 1; to: 10; stepSize: 1; suffix: ""; value: cfg_fullScrollSpeed; onPicked: v => cfg_fullScrollSpeed = v }
        }
        Kirigami.Separator { visible: page.sectionHit("Buttons"); Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Buttons") }
        RowLayout { visible: page.hit("Buttons", "Spread across the full width fill available space playback controls")
            Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Spread across the full width"); checked: cfg_fullFillControls; onToggled: cfg_fullFillControls = checked }
        }
        Kirigami.Separator { visible: page.sectionHit("On the desktop"); Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("On the desktop") }
        RowLayout { visible: page.hit("On the desktop", "Background: Standard Transparent Transparent with shadow Only matters if the widget is placed on the desktop; on the panel the popup always uses Plasma's popup background.")
            Kirigami.FormData.label: i18n("Background:")
            ChoiceGroup { options: [i18n("Standard"), i18n("Transparent"), i18n("Transparent with shadow")]; value: cfg_fullBackground; onPicked: v => cfg_fullBackground = v }
            Kirigami.ContextualHelpButton { toolTipText: i18n("Only matters if the widget is placed on the desktop; on the panel the popup always uses Plasma's popup background.") }
        }

        Kirigami.PlaceholderMessage {
            visible: page.query !== "" && page.totalHits === 0
            Layout.fillWidth: true
            Layout.topMargin: Kirigami.Units.gridUnit * 2
            icon.name: "edit-find"
            text: i18n("No settings on this page match \u201C%1\u201D", page.query)
            explanation: page.otherPagesText
        }
    }
}
