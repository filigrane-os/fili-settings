// Keyboard: the layouts of the keyboard, one row each with its variant (several layouts: the keyboard switches between
// them), and a field to try them. Reads `fili-keyboard get --json`, `layouts` and the `variants` of each layout; a change
// runs `fili-keyboard set LAYOUTS [VARIANTS]` ("fr,us" "bepo_afnor,"), which niri validates before it reloads. The options
// (compose:caps) are kept.
import QtQuick
import Fili.Settings
import Fili.UI

Column {
    id: pane
    property var host
    readonly property var v: host ? host.valuesOf("keyboard") : null
    readonly property bool busy: host ? host.busy : true
    readonly property var current: v && v.current ? v.current : null
    readonly property var layouts: current && current.layout ? current.layout.split(",") : []
    readonly property var variants: {
        const list = current && current.variant !== undefined ? current.variant.split(",") : [];
        return layouts.map((l, i) => list[i] || "");
    }
    readonly property var choices: v && v.layouts ? v.layouts.map(l => ({ value: l.id, label: l.name })) : []
    width: parent ? parent.width : 0
    spacing: FiliTheme.space5

    // Sends the list of layouts and variants, without the variants when none is chosen
    function apply(ls, vs) {
        const variant = vs.some(x => x !== "") ? " " + vs.join(",") : "";
        host.set("set-keyboard", ls.join(",") + variant);
    }
    function change(i, layout, variant) {
        const ls = layouts.slice(), vs = variants.slice();
        ls[i] = layout;
        vs[i] = variant;
        apply(ls, vs);
    }
    function remove(i) {
        apply(layouts.filter((_, j) => j !== i), variants.filter((_, j) => j !== i));
    }

    PaneSection {
        id: layoutSection
        title: Fili.tr("Layouts")
        readonly property real removeWidth: 28
        readonly property real cell: (width - removeWidth - 2 * FiliTheme.space2) / 2
        Repeater {
            model: pane.layouts
            Row {
                id: layoutRow
                required property string modelData
                required property int index
                readonly property var variantChoices: {
                    const list = pane.v && pane.v.variants && pane.v.variants[modelData] ? pane.v.variants[modelData] : [];
                    return [{ value: "", label: Fili.tr("Standard") }].concat(list.map(x => ({ value: x.id, label: x.name })));
                }
                spacing: FiliTheme.space2
                FiliSelect {
                    width: layoutSection.cell
                    model: pane.choices
                    current: layoutRow.modelData
                    enabledState: !pane.busy
                    Accessible.name: Fili.tr("Layout")
                    onPicked: value => { if (value !== layoutRow.modelData) pane.change(layoutRow.index, value, ""); }
                }
                FiliSelect {
                    width: layoutSection.cell
                    model: layoutRow.variantChoices
                    current: pane.variants[layoutRow.index]
                    enabledState: !pane.busy && layoutRow.variantChoices.length > 1
                    Accessible.name: Fili.tr("Variant")
                    onPicked: value => pane.change(layoutRow.index, layoutRow.modelData, value)
                }
                FiliIconButton {
                    anchors.verticalCenter: parent.verticalCenter
                    width: layoutSection.removeWidth
                    name: "minus"
                    tip: Fili.tr("Remove this layout")
                    enabledState: !pane.busy && pane.layouts.length > 1
                    onClicked: pane.remove(layoutRow.index)
                }
            }
        }
        Row {
            spacing: FiliTheme.space3
            FiliButton {
                anchors.verticalCenter: parent.verticalCenter
                label: Fili.tr("Add a Layout")
                iconName: "plus"
                enabledState: !pane.busy && pane.layouts.length > 0 && pane.layouts.length < 4
                onClicked: pane.apply(pane.layouts.concat([pane.layouts.indexOf("us") < 0 ? "us" : "fr"]), pane.variants.concat([""]))
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: pane.width - x
                visible: pane.layouts.length > 1
                elide: Text.ElideRight
                text: Fili.tr("The first one is used at login; the keyboard switches between them.")
                font.family: FiliTheme.font
                font.pixelSize: FiliTheme.sizeSmall
                color: FiliTheme.textSecondary
            }
        }
        Text {
            width: parent.width
            visible: pane.v !== null && pane.layouts.length === 0
            wrapMode: Text.Wrap
            text: Fili.tr("The layout of the keyboard cannot be read: fili-keyboard is missing.")
            font.family: FiliTheme.font
            font.pixelSize: FiliTheme.sizeSmall
            color: FiliTheme.textSecondary
        }
    }

    PaneSection {
        title: Fili.tr("Backlight")
        visible: pane.v !== null && pane.v.backlight !== null && pane.v.backlight !== undefined
        PaneRow {
            label: Fili.tr("Brightness of the keys")
            PercentSlider {
                percent: pane.v && pane.v.backlight ? pane.v.backlight : 0
                enabledState: !pane.busy
                changing: pane.host ? pane.host.changing : false
                accessibleName: Fili.tr("Brightness of the keys")
                onChosen: p => pane.host.set("set-keyboard-backlight", String(p))
            }
        }
    }

    PaneSection {
        title: Fili.tr("Try It")
        visible: pane.layouts.length > 0
        FiliTextField {
            width: parent.width
            placeholder: Fili.tr("Type here to try the layout")
        }
        Text {
            width: parent.width
            visible: pane.current !== null && pane.current.options !== ""
            elide: Text.ElideRight
            text: pane.current ? Fili.tr("Options: %1").replace("%1", pane.current.options) : ""
            font.family: FiliTheme.font
            font.pixelSize: FiliTheme.sizeSmall
            color: FiliTheme.textSecondary
        }
    }
}
