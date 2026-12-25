import QtQuick
import QtQuick.Effects
import org.kde.kirigami as Kirigami

// Single line of text that can marquee-scroll, elide or fade when it overflows.
Item {
    id: st

    property string text
    property font font: Kirigami.Theme.defaultFont
    property color color: Kirigami.Theme.textColor
    property int alignment: Qt.AlignLeft          // Qt.AlignLeft / AlignHCenter / AlignRight
    property bool scrollEnabled: true
    property int scrollMode: 0                     // 0 always, 1 only on hover, 2 always except hover
    property bool hovered: false
    property bool playing: true
    property bool pauseWhenNotPlaying: false
    property bool resetOnPause: false
    property int speed: 3                          // 1..10
    property int truncStyle: 1                     // 0 elide, 1 fade out, 2 none

    implicitWidth: measure.implicitWidth
    implicitHeight: measure.implicitHeight
    clip: true

    Text {
        id: measure
        visible: false
        text: st.text
        font: st.font
        textFormat: Text.PlainText
    }

    readonly property bool overflow: measure.implicitWidth > width + 0.5
    readonly property bool wantScroll: scrollEnabled && overflow && text !== ""
        && (scrollMode === 0 || (scrollMode === 1 && hovered) || (scrollMode === 2 && !hovered))
    readonly property bool held: pauseWhenNotPlaying && !playing
    readonly property real gap: Kirigami.Units.gridUnit * 2
    readonly property real cycle: measure.implicitWidth + gap
    readonly property bool scrolling: wantScroll || offset > 0.5
    property real offset: 0

    // ── marquee animation ──
    SequentialAnimation {
        id: marquee
        loops: Animation.Infinite
        running: st.wantScroll && !(st.held && st.resetOnPause) && st.visible
        paused: running && st.held && !st.resetOnPause
        PauseAnimation { duration: 1400 }
        NumberAnimation {
            target: st; property: "offset"
            from: 0; to: st.cycle
            duration: Math.max(1, st.cycle / (12 + st.speed * 9) * 1000)
            easing.type: Easing.Linear
        }
        onRunningChanged: if (!running && st.offset > 0) settle.restart()
    }
    NumberAnimation {
        id: settle
        target: st; property: "offset"; to: 0
        duration: Kirigami.Units.longDuration * 2
        easing.type: Easing.OutCubic
    }
    onTextChanged: { offset = 0; if (marquee.running) marquee.restart() }

    // ── fade mask (used for "Fade out" style and while scrolling) ──
    readonly property bool fadeActive: overflow && (truncStyle === 1 || scrolling)
    readonly property real fadeLen: Math.min(Kirigami.Units.gridUnit * 1.5, width / 4)

    Item {
        id: mask
        anchors.fill: parent
        visible: false
        layer.enabled: true
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: st.scrolling && st.offset > 0.5 ? "transparent" : "black" }
                GradientStop { position: st.width > 0 ? st.fadeLen / st.width : 0; color: "black" }
                GradientStop { position: st.width > 0 ? 1 - st.fadeLen / st.width : 1; color: "black" }
                GradientStop { position: 1; color: "transparent" }
            }
        }
    }

    Item {
        id: textLayer
        anchors.fill: parent
        layer.enabled: st.fadeActive
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: mask
            maskThresholdMin: 0.0
            maskSpreadAtMin: 1.0
        }

        Text {
            id: primary
            anchors.verticalCenter: parent.verticalCenter
            x: st.scrolling ? -st.offset : 0
            width: st.scrolling ? implicitWidth : st.width
            text: st.text
            font: st.font
            color: st.color
            textFormat: Text.PlainText
            elide: (!st.scrolling && st.truncStyle === 0) ? Text.ElideRight : Text.ElideNone
            horizontalAlignment: st.overflow ? Text.AlignLeft
                               : st.alignment === Qt.AlignHCenter ? Text.AlignHCenter
                               : st.alignment === Qt.AlignRight ? Text.AlignRight : Text.AlignLeft
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: st.scrolling
            x: primary.x + measure.implicitWidth + st.gap
            text: st.text
            font: st.font
            color: st.color
            textFormat: Text.PlainText
        }
    }
}
