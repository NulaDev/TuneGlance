import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Dialogs as Dialogs
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import "search.js" as Search
import org.kde.iconthemes as KIconThemes

KCM.SimpleKCM {
    id: page

    // ── settings search ──
    property string query: ""
    readonly property string pageKey: "panel"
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





    property bool cfg_panelShowIcon
    property bool cfg_panelShowText
    property bool cfg_panelShowPrev
    property bool cfg_panelShowPlayPause
    property bool cfg_panelShowNext
    property bool cfg_panelFitText
    property int cfg_panelFitLimit
    property int cfg_panelMaxWidth
    property bool cfg_panelUseFixedWidth
    property int cfg_panelFixedWidth
    property bool cfg_panelFillSpace
    property bool cfg_panelUseCover
    property bool cfg_panelCoverFallback
    property string cfg_panelIcon
    property int cfg_panelIconSize
    property int cfg_panelCoverRadius
    property int cfg_panelTitlePos
    property int cfg_panelArtistPos
    property int cfg_panelAlbumPos
    property bool cfg_panelHideAlbumSingles
    property int cfg_panelTextAlign
    property int cfg_panelTruncStyle
    property bool cfg_panelScrollEnabled
    property int cfg_panelScrollMode
    property int cfg_panelScrollSpeed
    property bool cfg_panelScrollPauseNotPlaying
    property bool cfg_panelScrollResetOnPause
    property int cfg_panelControlsSize
    property bool cfg_panelControlsSpacing
    property bool cfg_panelBgProgress
    property bool cfg_panelBgCoverColors
    property int cfg_panelBgRadius
    property bool cfg_tooltipShowVolume
    property bool cfg_tooltipShowPlayer
    property bool cfg_panelHideKeybindTooltip

    KIconThemes.IconDialog {
        id: iconDialog
        onIconNameChanged: if (iconName !== "") cfg_panelIcon = iconName
    }

    Kirigami.FormLayout {
        Kirigami.Separator { visible: page.sectionHit("What to show"); Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("What to show") }
        RowLayout { visible: page.hit("What to show", "Album cover / icon")
            Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Album cover / icon"); checked: cfg_panelShowIcon; onToggled: cfg_panelShowIcon = checked }
        }
        RowLayout { visible: page.hit("What to show", "Song text")
            Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Song text"); checked: cfg_panelShowText; onToggled: cfg_panelShowText = checked }
        }
        RowLayout { visible: page.hit("What to show", "Previous button skip backward control")
            Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Previous button"); checked: cfg_panelShowPrev; onToggled: cfg_panelShowPrev = checked }
        }
        RowLayout { visible: page.hit("What to show", "Play / pause button control")
            Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Play / pause button"); checked: cfg_panelShowPlayPause; onToggled: cfg_panelShowPlayPause = checked }
        }
        RowLayout { visible: page.hit("What to show", "Next button skip forward control")
            Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Next button"); checked: cfg_panelShowNext; onToggled: cfg_panelShowNext = checked }
        }
        Kirigami.Separator { visible: page.sectionHit("Width"); Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Width") }
        RowLayout { visible: page.hit("Width", "Fit width to the song text The widget grows to show the whole title, up to the limit below. Longer titles scroll. size")
            Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Fit width to the song text"); checked: cfg_panelFitText; onToggled: cfg_panelFitText = checked }
            Kirigami.ContextualHelpButton { toolTipText: i18n("The widget grows to show the whole title, up to the limit below. Longer titles scroll.") }
        }
        RowLayout { visible: page.hit("Width", "Grow up to: Titles longer than this scroll instead of stretching the widget across the panel. fit limit maximum huge long text size")
            enabled: cfg_panelFitText; Kirigami.FormData.label: i18n("Grow up to:")
            QQC2.SpinBox { from: 80; to: 3000; value: cfg_panelFitLimit; onValueModified: cfg_panelFitLimit = value
                textFromValue: (v, l) => v + " px"; valueFromText: (t, l) => parseInt(t) }
            Kirigami.ContextualHelpButton { toolTipText: i18n("Titles longer than this scroll instead of stretching the widget across the panel.") }
        }
        RowLayout { visible: page.hit("Width", "Maximum width: Longer text scrolls or is cut off. size")
            enabled: !cfg_panelFitText && !cfg_panelUseFixedWidth; Kirigami.FormData.label: i18n("Maximum width:")
            QQC2.SpinBox { from: 40; to: 2000; value: cfg_panelMaxWidth; onValueModified: cfg_panelMaxWidth = value
                textFromValue: (v, l) => v + " px"; valueFromText: (t, l) => parseInt(t) }
            Kirigami.ContextualHelpButton { toolTipText: i18n("Longer text scrolls or is cut off.") }
        }
        RowLayout { visible: page.hit("Width", "Use a fixed width size")
            enabled: !cfg_panelFitText; Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Use a fixed width"); checked: cfg_panelUseFixedWidth; onToggled: cfg_panelUseFixedWidth = checked }
        }
        RowLayout { visible: page.hit("Width", "Fixed width: size")
            enabled: cfg_panelUseFixedWidth; Kirigami.FormData.label: i18n("Fixed width:")
            QQC2.SpinBox { from: 20; to: 2000; value: cfg_panelFixedWidth; onValueModified: cfg_panelFixedWidth = value
                textFromValue: (v, l) => v + " px"; valueFromText: (t, l) => parseInt(t) }
        }
        RowLayout { visible: page.hit("Width", "Fill free space in the panel Stretches like a panel spacer. expand size")
            Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Fill free space in the panel"); checked: cfg_panelFillSpace; onToggled: cfg_panelFillSpace = checked }
            Kirigami.ContextualHelpButton { toolTipText: i18n("Stretches like a panel spacer.") }
        }
        Kirigami.Separator { visible: page.sectionHit("Album cover"); Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Album cover") }
        RowLayout { visible: page.hit("Album cover", "Show the album cover art artwork icon")
            Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Show the album cover"); checked: cfg_panelUseCover; onToggled: cfg_panelUseCover = checked }
        }
        RowLayout { visible: page.hit("Album cover", "Show the icon when there is no cover fallback")
            enabled: cfg_panelUseCover; Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Show the icon when there is no cover"); checked: cfg_panelCoverFallback; onToggled: cfg_panelCoverFallback = checked }
        }
        RowLayout { visible: page.hit("Album cover", "Icon choose")
            Kirigami.FormData.label: i18n("Icon:")
            QQC2.Button {
                icon.name: cfg_panelIcon
                icon.width: Kirigami.Units.iconSizes.medium
                icon.height: Kirigami.Units.iconSizes.medium
                onClicked: iconDialog.open()
                QQC2.ToolTip.visible: hovered
                QQC2.ToolTip.text: cfg_panelIcon
            }
        }
        RowLayout { visible: page.hit("Album cover", "Size: cover icon")
            Kirigami.FormData.label: i18n("Size:")
            ConfigSlider { from: 30; to: 100; stepSize: 5; suffix: "%"; value: cfg_panelIconSize; onPicked: v => cfg_panelIconSize = v }
        }
        RowLayout { visible: page.hit("Album cover", "Corner radius: round cover")
            enabled: cfg_panelUseCover; Kirigami.FormData.label: i18n("Corner radius:")
            ConfigSlider { from: 0; to: 24; stepSize: 1; suffix: " px"; value: cfg_panelCoverRadius; onPicked: v => cfg_panelCoverRadius = v }
        }
        Kirigami.Separator { visible: page.sectionHit("Song text"); Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Song text") }
        RowLayout { visible: page.hit("Song text", "Title: Hidden First line Second line song title position")
            Kirigami.FormData.label: i18n("Title:")
            ChoiceGroup { options: [i18n("Hidden"), i18n("First line"), i18n("Second line")]; value: cfg_panelTitlePos; onPicked: v => cfg_panelTitlePos = v }
        }
        RowLayout { visible: page.hit("Song text", "Artist: Hidden First line Second line artists position")
            Kirigami.FormData.label: i18n("Artist:")
            ChoiceGroup { options: [i18n("Hidden"), i18n("First line"), i18n("Second line")]; value: cfg_panelArtistPos; onPicked: v => cfg_panelArtistPos = v }
        }
        RowLayout { visible: page.hit("Song text", "Album: Hidden First line Second line album title position")
            Kirigami.FormData.label: i18n("Album:")
            ChoiceGroup { options: [i18n("Hidden"), i18n("First line"), i18n("Second line")]; value: cfg_panelAlbumPos; onPicked: v => cfg_panelAlbumPos = v }
        }
        RowLayout { visible: page.hit("Song text", "Hide the album name for singles Hides the album when it has the same name as the song.")
            Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Hide the album name for singles"); checked: cfg_panelHideAlbumSingles; onToggled: cfg_panelHideAlbumSingles = checked }
            Kirigami.ContextualHelpButton { toolTipText: i18n("Hides the album when it has the same name as the song.") }
        }
        RowLayout { visible: page.hit("Song text", "Alignment: Left Center Right song text alignment")
            Kirigami.FormData.label: i18n("Alignment:")
            ChoiceGroup { options: [i18n("Left"), i18n("Center"), i18n("Right")]; value: cfg_panelTextAlign; onPicked: v => cfg_panelTextAlign = v }
        }
        RowLayout { visible: page.hit("Song text", "Text that doesn't fit: Cut off with … Fade out Cut off Used when the text isn't scrolling. truncated elide")
            Kirigami.FormData.label: i18n("Text that doesn't fit:")
            ChoiceGroup { options: [i18n("Cut off with …"), i18n("Fade out"), i18n("Cut off")]; value: cfg_panelTruncStyle; onPicked: v => cfg_panelTruncStyle = v }
            Kirigami.ContextualHelpButton { toolTipText: i18n("Used when the text isn't scrolling.") }
        }
        Kirigami.Separator { visible: page.sectionHit("Text scrolling"); Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Text scrolling") }
        RowLayout { visible: page.hit("Text scrolling", "Scroll text that doesn't fit marquee enabled long huge")
            Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Scroll text that doesn't fit"); checked: cfg_panelScrollEnabled; onToggled: cfg_panelScrollEnabled = checked }
        }
        RowLayout { visible: page.hit("Text scrolling", "When: Always Only when the mouse is over it Except when the mouse is over it overflows hover")
            enabled: cfg_panelScrollEnabled; Kirigami.FormData.label: i18n("When:")
            ChoiceGroup { options: [i18n("Always"), i18n("Only when the mouse is over it"), i18n("Except when the mouse is over it")]; value: cfg_panelScrollMode; onPicked: v => cfg_panelScrollMode = v }
        }
        RowLayout { visible: page.hit("Text scrolling", "Speed: scroll")
            enabled: cfg_panelScrollEnabled; Kirigami.FormData.label: i18n("Speed:")
            ConfigSlider { from: 1; to: 10; stepSize: 1; suffix: ""; value: cfg_panelScrollSpeed; onPicked: v => cfg_panelScrollSpeed = v }
        }
        RowLayout { visible: page.hit("Text scrolling", "Pause while the music is paused scrolling not playing")
            enabled: cfg_panelScrollEnabled; Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Pause while the music is paused"); checked: cfg_panelScrollPauseNotPlaying; onToggled: cfg_panelScrollPauseNotPlaying = checked }
        }
        RowLayout { visible: page.hit("Text scrolling", "Jump back to the start when paused reset position")
            enabled: cfg_panelScrollEnabled && cfg_panelScrollPauseNotPlaying; Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Jump back to the start when paused"); checked: cfg_panelScrollResetOnPause; onToggled: cfg_panelScrollResetOnPause = checked }
        }
        Kirigami.Separator { visible: page.sectionHit("Buttons"); Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Buttons") }
        RowLayout { visible: page.hit("Buttons", "Size: controls playback")
            Kirigami.FormData.label: i18n("Size:")
            ConfigSlider { from: 30; to: 100; stepSize: 5; suffix: "%"; value: cfg_panelControlsSize; onPicked: v => cfg_panelControlsSize = v }
        }
        RowLayout { visible: page.hit("Buttons", "Space between buttons controls spacing")
            Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Space between buttons"); checked: cfg_panelControlsSpacing; onToggled: cfg_panelControlsSpacing = checked }
        }
        Kirigami.Separator { visible: page.sectionHit("Background"); Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Background") }
        RowLayout { visible: page.hit("Background", "Show song progress media progress")
            Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Show song progress"); checked: cfg_panelBgProgress; onToggled: cfg_panelBgProgress = checked }
        }
        RowLayout { visible: page.hit("Background", "Tint with album cover colours Needs the album cover to be shown. colors")
            Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Tint with album cover colours"); checked: cfg_panelBgCoverColors; onToggled: cfg_panelBgCoverColors = checked }
            Kirigami.ContextualHelpButton { toolTipText: i18n("Needs the album cover to be shown.") }
        }
        RowLayout { visible: page.hit("Background", "Corner radius: background radius round")
            Kirigami.FormData.label: i18n("Corner radius:")
            ConfigSlider { from: 0; to: 24; stepSize: 1; suffix: " px"; value: cfg_panelBgRadius; onPicked: v => cfg_panelBgRadius = v }
        }
        Kirigami.Separator { visible: page.sectionHit("Hover tooltip"); Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Hover tooltip") }
        RowLayout { visible: page.hit("Hover tooltip", "Volume bar")
            Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Volume bar"); checked: cfg_tooltipShowVolume; onToggled: cfg_tooltipShowVolume = checked }
        }
        RowLayout { visible: page.hit("Hover tooltip", "Player name playing in")
            Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Player name"); checked: cfg_tooltipShowPlayer; onToggled: cfg_tooltipShowPlayer = checked }
        }
        RowLayout { visible: page.hit("Hover tooltip", "Mouse shortcuts hint keybinds middle-click scroll")
            Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Mouse shortcuts hint"); checked: !cfg_panelHideKeybindTooltip; onToggled: cfg_panelHideKeybindTooltip = !checked }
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
