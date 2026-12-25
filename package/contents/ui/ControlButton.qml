import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

// Round icon button with hover glow, press squash and a bounce when the icon changes.
Item {
    id: btn

    property string iconName
    property real iconSize: Kirigami.Units.iconSizes.small
    property real padding: Math.round(iconSize * 0.3)
    property bool checked: false        // toggle state (shuffle / loop)
    property bool filled: false         // big accent play button
    property string toolTip: ""
    signal clicked()

    QQC2.ToolTip.visible: toolTip !== "" && mouse.containsMouse
    QQC2.ToolTip.text: toolTip
    QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay

    implicitWidth: iconSize + padding * 2
    implicitHeight: iconSize + padding * 2
    opacity: enabled ? 1 : 0.35
    Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration } }

    Rectangle {
        id: bg
        anchors.centerIn: parent
        width: Math.min(parent.width, parent.height)
        height: width
        radius: width / 2
        color: btn.filled ? Kirigami.Theme.highlightColor
             : btn.checked ? Kirigami.Theme.highlightColor
             : Kirigami.Theme.textColor
        opacity: btn.filled ? (mouse.containsMouse ? 1 : 0.9)
               : btn.checked ? (mouse.containsMouse ? 0.35 : 0.22)
               : (mouse.containsMouse ? 0.12 : 0)
        scale: mouse.pressed ? 0.9 : (mouse.containsMouse && btn.filled ? 1.06 : 1)
        Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutBack } }
        Behavior on color { ColorAnimation { duration: Kirigami.Units.longDuration } }
    }

    Kirigami.Icon {
        id: icon
        anchors.centerIn: parent
        width: btn.iconSize
        height: btn.iconSize
        source: btn.iconName
        color: btn.filled ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
        isMask: btn.filled
        scale: mouse.pressed ? 0.82 : 1
        Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutBack } }
    }

    SequentialAnimation {
        id: bounce
        NumberAnimation { target: icon; property: "rotation"; to: -12; duration: Kirigami.Units.shortDuration; easing.type: Easing.OutQuad }
        NumberAnimation { target: icon; property: "rotation"; to: 0; duration: Kirigami.Units.longDuration; easing.type: Easing.OutBack }
    }
    onIconNameChanged: if (Kirigami.Units.longDuration > 0) bounce.restart()

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: btn.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
    }
}
