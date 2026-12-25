import QtQuick
import org.kde.kirigami as Kirigami

// Staggered "fade + slide up" used when the popup opens.
ParallelAnimation {
    id: rev
    property Item item
    property Translate slide
    property int delay: 0
    property real fromY: Kirigami.Units.gridUnit * 0.8
    property int base: Kirigami.Units.longDuration

    SequentialAnimation {
        PropertyAction { target: rev.item; property: "opacity"; value: 0 }
        PauseAnimation { duration: rev.delay }
        NumberAnimation { target: rev.item; property: "opacity"; to: 1; duration: rev.base * 1.6; easing.type: Easing.OutCubic }
    }
    SequentialAnimation {
        PropertyAction { target: rev.slide; property: "y"; value: rev.fromY }
        PauseAnimation { duration: rev.delay }
        NumberAnimation { target: rev.slide; property: "y"; to: 0; duration: rev.base * 2; easing.type: Easing.OutQuint }
    }
}
