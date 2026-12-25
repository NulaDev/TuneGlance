import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2

// Vertical group of radio buttons bound to an int config value.
ColumnLayout {
    id: g
    property var options: []
    property int value: 0
    signal picked(int v)
    spacing: 0
    Repeater {
        model: g.options
        delegate: QQC2.RadioButton {
            required property int index
            required property var modelData
            text: modelData
            checked: g.value === index
            onToggled: if (checked) g.picked(index)
        }
    }
}
