// A level from `min` to 100 %: the slider and its percentage beside it. The value under the finger while it moves, the
// one read otherwise; `chosen(percent)` once the finger is lifted (one command per move, not one per step).
import QtQuick
import Fili.UI

Row {
    id: root
    property int percent: 0
    property int min: 0
    property bool enabledState: true
    // A change runs (host.changing): the level chosen stays shown until it ends, the one read is still the old one
    property bool changing: false
    // false: there is nothing to set, no percentage is shown
    property bool known: true
    property string accessibleName
    signal chosen(int percent)
    spacing: FiliTheme.space2
    width: 240

    FiliSlider {
        id: slider
        property real held: -1
        anchors.verticalCenter: parent.verticalCenter
        width: root.width - shown.width - root.spacing
        value: held >= 0 ? held : Math.min(100, root.percent) / 100
        steps: 20
        enabledState: root.enabledState
        Accessible.name: root.accessibleName
        onMoved: v => held = Math.max(root.min / 100, v)
        onReleased: {
            if (held >= 0 && Math.round(held * 100) !== root.percent)
                root.chosen(Math.round(held * 100));
            else
                held = -1;
        }
    }
    // Back to the level read once the change ended (done or failed), unless the slider is being moved again
    function release() {
        if (!changing && !slider.dragging)
            slider.held = -1;
    }
    // Later: the end of the change and the level read come in one signal, in any order
    onPercentChanged: Qt.callLater(release)
    onChangingChanged: Qt.callLater(release)
    Text {
        id: shown
        width: 40
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignRight
        text: root.known ? Math.round(slider.value * 100) + " %" : ""
        font.family: FiliTheme.font
        font.pixelSize: FiliTheme.sizeSmall
        font.features: { "tnum": 1 }
        color: FiliTheme.textSecondary
    }
}
