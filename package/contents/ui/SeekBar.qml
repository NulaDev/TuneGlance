import QtQuick
import org.kde.kirigami as Kirigami

// Slim slider with a glide-along fill, grows on hover and shows a handle while hovered/dragged.
Item {
    id: bar

    property real value: 0              // 0..1
    property bool interactive: true
    property int glideDuration: 1000    // ms used to glide between value updates
    property color fillColor: Kirigami.Theme.highlightColor
    signal moved(real v)
    signal released(real v)
    signal wheelSteps(int steps)

    readonly property bool dragging: ma.pressed
    readonly property bool hovered: ma.containsMouse
    property real dragValue: 0
    readonly property real shownValue: Math.max(0, Math.min(1, dragging ? dragValue : value))

    implicitHeight: Kirigami.Units.gridUnit
    implicitWidth: Kirigami.Units.gridUnit * 8

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: (bar.hovered || bar.dragging) && bar.interactive ? 6 : 4
        radius: height / 2
        color: Qt.alpha(Kirigami.Theme.textColor, 0.15)
        Behavior on height { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutCubic } }
    }

    Rectangle {
        id: fill
        anchors.left: track.left
        anchors.verticalCenter: track.verticalCenter
        height: track.height
        radius: height / 2
        width: Math.max(height, track.width * bar.shownValue)
        color: bar.fillColor
        Behavior on width {
            enabled: !bar.dragging
            NumberAnimation { duration: bar.glideDuration; easing.type: Easing.Linear }
        }
        Behavior on color { ColorAnimation { duration: Kirigami.Units.longDuration * 2 } }
    }

    Rectangle {
        id: handle
        width: 12; height: 12; radius: 6
        anchors.verticalCenter: track.verticalCenter
        x: Math.max(0, Math.min(bar.width - width, fill.width - width / 2))
        color: Kirigami.Theme.backgroundColor
        border.width: 2
        border.color: bar.fillColor
        visible: bar.interactive
        scale: bar.hovered || bar.dragging ? 1 : 0
        Behavior on scale { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutBack } }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        anchors.topMargin: -4
        anchors.bottomMargin: -4
        hoverEnabled: true
        enabled: bar.interactive
        cursorShape: bar.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
        property real wheelAcc: 0
        function valueAt(x) { return bar.width > 0 ? Math.max(0, Math.min(1, x / bar.width)) : 0 }
        onPressed: mouse => { bar.dragValue = valueAt(mouse.x); bar.moved(bar.dragValue) }
        onPositionChanged: mouse => { if (pressed) { bar.dragValue = valueAt(mouse.x); bar.moved(bar.dragValue) } }
        onReleased: mouse => bar.released(valueAt(mouse.x))
        onWheel: wheel => {
            wheelAcc += wheel.angleDelta.y;
            while (wheelAcc >= 120) { bar.wheelSteps(1); wheelAcc -= 120 }
            while (wheelAcc <= -120) { bar.wheelSteps(-1); wheelAcc += 120 }
        }
    }
}
