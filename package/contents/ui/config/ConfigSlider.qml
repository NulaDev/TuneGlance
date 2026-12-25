import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2

RowLayout {
    id: s
    property alias from: slider.from
    property alias to: slider.to
    property alias stepSize: slider.stepSize
    property real value: 0
    property string suffix: ""
    signal picked(real v)
    QQC2.Slider {
        id: slider
        Layout.preferredWidth: 180
        snapMode: QQC2.Slider.SnapAlways
        value: s.value
        onMoved: s.picked(value)
    }
    QQC2.Label {
        text: Math.round(slider.value) + s.suffix
        opacity: 0.7
        Layout.minimumWidth: 36
    }
}
