import QtQuick
import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory { name: i18n("General"); icon: "configure";          source: "config/ConfigGeneral.qml" }
    ConfigCategory { name: i18n("Panel");   icon: "view-media-track";   source: "config/ConfigPanel.qml" }
    ConfigCategory { name: i18n("Popup");   icon: "view-list-details";  source: "config/ConfigPopup.qml" }
    ConfigCategory { name: i18n("Volume");  icon: "audio-volume-high";  source: "config/ConfigVolume.qml" }
}
