import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// Title + secondary line for the popup, slides in on track change.
ColumnLayout {
    id: tb

    property string line1
    property string line2
    property int textAlign: Qt.AlignHCenter
    property bool playing: false
    property int speed: 3
    property font baseFont: Kirigami.Theme.defaultFont
    property string trackKey
    readonly property alias slide: tbT

    transform: Translate { id: tbT }
    spacing: 2

    ScrollingText {
        Layout.fillWidth: true
        visible: text !== ""
        text: tb.line1
        font: Qt.font({ family: tb.baseFont.family,
                        pointSize: tb.baseFont.pointSize > 0 ? tb.baseFont.pointSize * 1.25 : 12,
                        weight: Font.Bold, italic: tb.baseFont.italic })
        alignment: tb.textAlign
        playing: tb.playing
        speed: tb.speed
        truncStyle: 1
    }
    ScrollingText {
        Layout.fillWidth: true
        visible: text !== ""
        text: tb.line2
        font: tb.baseFont
        color: Qt.alpha(Kirigami.Theme.textColor, 0.7)
        alignment: tb.textAlign
        playing: tb.playing
        speed: tb.speed
        truncStyle: 1
    }

    onTrackKeyChanged: if (visible && Kirigami.Units.longDuration > 0) trackAnim.restart()
    ParallelAnimation {
        id: trackAnim
        NumberAnimation { target: tb; property: "opacity"; from: 0; to: 1; duration: Kirigami.Units.longDuration * 2; easing.type: Easing.OutCubic }
        NumberAnimation { target: tbT; property: "x"; from: Kirigami.Units.gridUnit; to: 0; duration: Kirigami.Units.longDuration * 2.5; easing.type: Easing.OutQuint }
    }
}
