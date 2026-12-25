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
    readonly property string pageKey: "volume"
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





    property int cfg_volumeMethod
    property int cfg_volumeStep
    property bool cfg_osdShow
    property int cfg_osdLabel
    property int cfg_osdIcon

    Kirigami.FormLayout {
        Kirigami.Separator { visible: page.sectionHit("Volume control"); Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Volume control") }
        RowLayout { visible: page.hit("Volume control", "Change the volume of: Automatic The app (its own volume slider) The app's audio stream (Plasma mixer) The app option moves the volume slider inside the music app, but some apps ignore it. The audio stream option changes the app's volume in Plasma's audio mixer and works with every app. Automatic tries the app first and switches to the audio stream if the app ignores it. mpris pipewire pulseaudio method")
            Kirigami.FormData.label: i18n("Change the volume of:")
            ChoiceGroup { options: [i18n("Automatic"), i18n("The app (its own volume slider)"), i18n("The app's audio stream (Plasma mixer)")]; value: cfg_volumeMethod; onPicked: v => cfg_volumeMethod = v }
            Kirigami.ContextualHelpButton { toolTipText: i18n("The app option moves the volume slider inside the music app, but some apps ignore it. The audio stream option changes the app's volume in Plasma's audio mixer and works with every app. Automatic tries the app first and switches to the audio stream if the app ignores it.") }
        }
        RowLayout { visible: page.hit("Volume control", "Mouse wheel step: scroll volume step")
            Kirigami.FormData.label: i18n("Mouse wheel step:")
            QQC2.SpinBox { from: 1; to: 50; value: cfg_volumeStep; onValueModified: cfg_volumeStep = value
                textFromValue: (v, l) => v + "%"; valueFromText: (t, l) => parseInt(t) }
        }
        Kirigami.Separator { visible: page.sectionHit("Volume popup"); Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Volume popup") }
        RowLayout { visible: page.hit("Volume popup", "Show a popup when scrolling osd")
            Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Show a popup when scrolling"); checked: cfg_osdShow; onToggled: cfg_osdShow = checked }
        }
        RowLayout { visible: page.hit("Volume popup", "Label: Song title Player name (e.g. YouTube Music) osd volume popup label")
            enabled: cfg_osdShow; Kirigami.FormData.label: i18n("Label:")
            ChoiceGroup { options: [i18n("Song title"), i18n("Player name (e.g. YouTube Music)")]; value: cfg_osdLabel; onPicked: v => cfg_osdLabel = v }
        }
        RowLayout { visible: page.hit("Volume popup", "Icon: Album cover Player icon osd volume popup icon art")
            enabled: cfg_osdShow; Kirigami.FormData.label: i18n("Icon:")
            ChoiceGroup { options: [i18n("Album cover"), i18n("Player icon")]; value: cfg_osdIcon; onPicked: v => cfg_osdIcon = v }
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
