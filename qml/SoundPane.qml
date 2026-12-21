// Sound: where the sound goes and where it comes from, side by side, each with its volume. Reads `fili-sound status
// --json`; a change runs `fili-sound default ID`, `volume output|input PERCENT` or `mute output|input on|off` (wpctl, the
// same as the sound panel of the bar).
import QtQuick
import Fili.Settings
import Fili.UI

Column {
    id: pane
    property var host
    readonly property var v: host ? host.valuesOf("sound") : null
    readonly property bool busy: host ? host.busy : true
    readonly property bool available: v !== null && v.available === true
    width: parent ? parent.width : 0
    spacing: FiliTheme.space5

    Row {
        width: pane.width
        spacing: FiliTheme.space5
        visible: pane.available
        Repeater {
            model: [
                { key: "outputs", target: "output", setting: "set-sound-output", title: Fili.tr("Output"), icon: "speaker",
                  none: Fili.tr("No output") },
                { key: "inputs", target: "input", setting: "set-sound-input", title: Fili.tr("Input"), icon: "mic",
                  none: Fili.tr("No input") }
            ]
            PaneSection {
                id: side
                required property var modelData
                readonly property var devices: pane.v && pane.v[modelData.key] ? pane.v[modelData.key] : []
                readonly property var current: devices.find(d => d.default) || null
                width: (pane.width - FiliTheme.space5) / 2
                title: modelData.title
                FiliSelect {
                    width: side.width
                    model: side.devices.map(d => ({ value: d.id, label: d.name }))
                    current: side.current ? side.current.id : null
                    placeholder: side.modelData.none
                    enabledState: !pane.busy && side.devices.length > 1
                    Accessible.name: side.modelData.title
                    onPicked: value => pane.host.set(side.modelData.setting, String(value))
                }
                Row {
                    width: side.width
                    spacing: FiliTheme.space2
                    opacity: side.current ? 1 : 0.4
                    FiliIconButton {
                        id: mute
                        anchors.verticalCenter: parent.verticalCenter
                        name: side.current && side.current.muted ? "volume-x" : side.modelData.icon
                        tip: side.current && side.current.muted ? Fili.tr("Turn the sound back on") : Fili.tr("Mute")
                        toggled: side.current !== null && side.current.muted
                        enabledState: !pane.busy && side.current !== null
                        onClicked: pane.host.set("set-mute", side.modelData.target + (side.current.muted ? " off" : " on"))
                    }
                    FiliSlider {
                        id: slider
                        // The value under the finger while it moves, the device's otherwise
                        property real held: -1
                        anchors.verticalCenter: parent.verticalCenter
                        width: side.width - mute.width - percent.width - 2 * FiliTheme.space2
                        value: held >= 0 ? held : side.current ? Math.min(100, side.current.volume) / 100 : 0
                        steps: 20
                        enabledState: !pane.busy && side.current !== null
                        Accessible.name: Fili.tr("Volume")
                        onMoved: v => held = v
                        onReleased: {
                            if (held >= 0)
                                pane.host.set("set-volume", side.modelData.target + " " + Math.round(held * 100));
                            held = -1;
                        }
                    }
                    Text {
                        id: percent
                        width: 40
                        anchors.verticalCenter: parent.verticalCenter
                        horizontalAlignment: Text.AlignRight
                        text: side.current ? Math.round(slider.value * 100) + " %" : ""
                        font.family: FiliTheme.font
                        font.pixelSize: FiliTheme.sizeSmall
                        font.features: { "tnum": 1 }
                        color: FiliTheme.textSecondary
                    }
                }
            }
        }
    }

    Text {
        width: pane.width
        visible: pane.v !== null && !pane.available
        wrapMode: Text.Wrap
        text: pane.v && pane.v.failed ? Fili.tr("fili-sound does not answer: the sound devices cannot be read.")
                                      : Fili.tr("No sound server answers: PipeWire is not running in this session.")
        font.family: FiliTheme.font
        font.pixelSize: FiliTheme.sizeSmall
        color: FiliTheme.textSecondary
    }
}
