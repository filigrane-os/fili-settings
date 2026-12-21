// A few choices that each need a sentence, side by side (power modes, update channels): a FiliChoiceCard each, all as wide
// and as high as one another. `choices` = [{id, label, text}], `current` = the id chosen; `picked(id)` on another one.
import QtQuick
import Fili.Settings
import Fili.UI

Row {
    id: cards
    property var choices: []
    property string current
    property bool enabledState: true
    signal picked(string id)
    width: parent ? parent.width : 0
    spacing: FiliTheme.space2
    readonly property real tallest: {
        let h = 0;
        for (let i = 0; i < list.count; i++)
            if (list.itemAt(i))
                h = Math.max(h, list.itemAt(i).implicitHeight);
        return h;
    }
    Repeater {
        id: list
        model: cards.choices
        FiliChoiceCard {
            required property var modelData
            width: (cards.width - (cards.choices.length - 1) * cards.spacing) / Math.max(1, cards.choices.length)
            height: Math.max(implicitHeight, cards.tallest)
            label: modelData.label
            text: modelData.text
            selected: cards.current === modelData.id
            enabledState: cards.enabledState
            onClicked: if (!selected) cards.picked(modelData.id)
        }
    }
}
