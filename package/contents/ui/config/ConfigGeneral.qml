import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Dialogs as Dialogs
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import "search.js" as Search
import org.kde.plasma.private.mpris as Mpris

KCM.SimpleKCM {
    id: page

    // ── settings search ──
    property string query: ""
    readonly property string pageKey: "general"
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





    property int cfg_playerMode
    property string cfg_preferredPlayer
    property bool cfg_playerFallback
    property bool cfg_showWhenNoMedia
    property string cfg_noMediaText
    property bool cfg_useCustomFont
    property font cfg_customFont

    // running players for the "Only this player" dropdown
    Mpris.Mpris2Model { id: mpris }
    Instantiator {
        id: players
        model: mpris
        delegate: QtObject {
            readonly property int row: index
            readonly property string name: (model.desktopEntry ?? "") !== "" ? model.desktopEntry : (model.identity ?? (model.display ?? ""))
        }
        onObjectAdded: Qt.callLater(page.refreshPlayers)
        onObjectRemoved: Qt.callLater(page.refreshPlayers)
    }
    property var playerNames: []
    function refreshPlayers() {
        const list = [];
        if (cfg_preferredPlayer !== "") list.push(cfg_preferredPlayer);
        for (let i = 0; i < players.count; i++) {
            const o = players.objectAt(i);
            if (o && o.row > 0 && o.name !== "" && list.indexOf(o.name) < 0) list.push(o.name);
        }
        playerNames = list;
    }
    Component.onCompleted: refreshPlayers()
    QQC2.ButtonGroup { id: modeGroup }
    Dialogs.FontDialog {
        id: fontDialog
        title: i18n("Choose a font")
        selectedFont: cfg_customFont.family !== "" ? cfg_customFont : Kirigami.Theme.defaultFont
        onAccepted: cfg_customFont = selectedFont
    }

    Kirigami.FormLayout {
        Kirigami.Separator { visible: page.sectionHit("Music player"); Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Music player") }
        RowLayout { visible: page.hit("Music player", "Player Choose automatically Follows whichever player is currently active")
            Kirigami.FormData.label: i18n("Follow:")
            QQC2.RadioButton {
                text: i18n("Whichever player is active")
                QQC2.ButtonGroup.group: modeGroup
                checked: cfg_playerMode === 0
                onToggled: if (checked) cfg_playerMode = 0
            }
            Kirigami.ContextualHelpButton { toolTipText: i18n("Follows whichever player is currently active, like Plasma's own media controller.") }
        }
        RowLayout { visible: page.hit("Music player", "Always this player Select a player Refresh the list of running players")
            QQC2.RadioButton {
                text: i18n("Only this player:")
                QQC2.ButtonGroup.group: modeGroup
                checked: cfg_playerMode === 1
                onToggled: if (checked) cfg_playerMode = 1
            }
            QQC2.ComboBox {
                enabled: cfg_playerMode === 1
                Layout.minimumWidth: Kirigami.Units.gridUnit * 14
                model: page.playerNames
                currentIndex: page.playerNames.indexOf(cfg_preferredPlayer)
                displayText: currentIndex < 0 ? i18n("Select a player…") : currentText
                onActivated: idx => cfg_preferredPlayer = page.playerNames[idx]
            }
            QQC2.Button {
                icon.name: "view-refresh"
                enabled: cfg_playerMode === 1
                onClicked: page.refreshPlayers()
                QQC2.ToolTip.visible: hovered
                QQC2.ToolTip.text: i18n("Refresh the list of running players")
            }
            Kirigami.ContextualHelpButton { toolTipText: i18n("Start the player and press refresh if it isn't listed. It is also recognised if the app shows up under another name (e.g. YouTube Music / Pear Desktop).") }
        }
        RowLayout { visible: page.hit("Music player", "If it isn't running, follow any player fallback")
            enabled: cfg_playerMode === 1; Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("If it isn't running, follow any player"); checked: cfg_playerFallback; onToggled: cfg_playerFallback = checked }
        }
        Kirigami.Separator { visible: page.sectionHit("When nothing is playing"); Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("When nothing is playing") }
        RowLayout { visible: page.hit("When nothing is playing", "Keep the widget visible When off, the widget shrinks away when no player is running and slides back in when music starts. hide no media found")
            Kirigami.FormData.label: ""
            QQC2.CheckBox { text: i18n("Keep the widget visible"); checked: cfg_showWhenNoMedia; onToggled: cfg_showWhenNoMedia = checked }
            Kirigami.ContextualHelpButton { toolTipText: i18n("When off, the widget shrinks away when no player is running and slides back in when music starts.") }
        }
        RowLayout { visible: page.hit("When nothing is playing", "Text to show No media found")
            enabled: cfg_showWhenNoMedia
            Kirigami.FormData.label: i18n("Text to show:")
            QQC2.TextField { Layout.minimumWidth: Kirigami.Units.gridUnit * 14; text: cfg_noMediaText; onTextEdited: cfg_noMediaText = text }
        }
        Kirigami.Separator { visible: page.sectionHit("Font"); Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Font") }
        RowLayout { visible: page.hit("Font", "Custom font Choose")
            Kirigami.FormData.label: i18n("Custom font:")
            QQC2.CheckBox { id: fontCheck; checked: cfg_useCustomFont; onToggled: cfg_useCustomFont = checked }
            QQC2.Button {
                enabled: fontCheck.checked
                icon.name: "font-select-symbolic"
                text: cfg_useCustomFont && cfg_customFont.family !== "" ? cfg_customFont.family + " " + cfg_customFont.pointSize + "pt" : i18n("Choose…")
                onClicked: fontDialog.open()
            }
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
