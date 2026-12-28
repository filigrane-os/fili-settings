// A level from `min` to 100 %: the slider and its percentage beside it. The value under the finger while it moves, the
// one read otherwise; `chosen(percent)` once the finger is lifted (one command per move, not one per step).
import QtQuick
import Fili.UI

Row {
    id: root
    property int percent: 0
    property int min: 0
    property bool enabledState: true
    property string accessibleName
    signal chosen(int percent)
    spacing: FiliTheme.space2
    width: 240

    FiliSlider {
        id: slider
        property real held: -1
        anchors.verticalCenter: parent.verticalCenter
        width: root.width - shown.width - root.spacing
        value: held >= 0 ? held : root.percent / 100
        steps: 20
        enabledState: root.enabledState
        Accessible.name: root.accessibleName
        onMoved: v => held = Math.max(root.min / 100, v)
        // The level chosen stays shown while its command runs: the one read is still the old one
        onReleased: {
            if (held >= 0 && Math.round(held * 100) !== root.percent)
                root.chosen(Math.round(held * 100));
            else
                held = -1;
        }
    }
    // Back to the level read once the pane was read again, or the change ended (done or failed)
    onPercentChanged: slider.held = -1
    onEnabledStateChanged: {
        if (enabledState)
            slider.held = -1;
    }
    Text {
        id: shown
        width: 40
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignRight
        text: Math.round(slider.value * 100) + " %"
        font.family: FiliTheme.font
        font.pixelSize: FiliTheme.sizeSmall
        font.features: { "tnum": 1 }
        color: FiliTheme.textSecondary
    }
}
