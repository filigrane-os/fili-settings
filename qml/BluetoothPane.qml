// Bluetooth: on or off, the devices paired with this computer as a grid of cards (connect, disconnect, forget) and, after
// a search, the devices around that can be paired. Reads `fili-bt list --json`; a change runs `fili-bt power on|off`,
// `scan 8`, `connect|disconnect|forget|pair ADDRESS` (bluetoothctl, the same as the Bluetooth panel of the bar).
import QtQuick
import Fili.Settings
import Fili.UI

Column {
    id: pane
    property var host
    readonly property var v: host ? host.valuesOf("bluetooth") : null
    readonly property bool busy: host ? host.busy : true
    readonly property bool available: v !== null && v.available === true
    readonly property bool powered: available && v.powered === true
    readonly property var devices: v && v.devices ? v.devices : []
    readonly property var paired: devices.filter(d => d.paired)
    readonly property var around: devices.filter(d => !d.paired && d.name)
    width: parent ? parent.width : 0
    spacing: FiliTheme.space5

    function icon(d) {
        const i = d.icon || "";
        return i.indexOf("audio") === 0 ? "headphones" : i === "input-mouse" ? "mouse" : i === "input-keyboard" ? "keyboard"
             : i.indexOf("phone") === 0 ? "phone" : i.indexOf("computer") === 0 ? "monitor" : "bluetooth";
    }
    function state(d) {
        const s = d.connected ? Fili.tr("Connected") : d.paired ? Fili.tr("Not connected") : Fili.tr("Not paired");
        return d.battery !== null && d.battery !== undefined ? s + " · " + Fili.tr("Battery %1 %").replace("%1", d.battery) : s;
    }

    // A device: its icon, name and state, and what can be done with it
    component DeviceCard: Rectangle {
        id: card
        required property var modelData
        width: (pane.width - FiliTheme.space2) / 2
        height: content.implicitHeight + 2 * FiliTheme.space3
        radius: FiliTheme.radiusControl
        color: FiliTheme.surface
        border.width: FiliTheme.borderWidth
        border.color: modelData.connected ? FiliTheme.accentColor : FiliTheme.border
        Column {
            id: content
            x: FiliTheme.space3
            y: FiliTheme.space3
            width: card.width - 2 * FiliTheme.space3
            spacing: FiliTheme.space2
            Row {
                width: parent.width
                spacing: FiliTheme.space2
                FiliIcon {
                    id: glyph
                    anchors.verticalCenter: parent.verticalCenter
                    name: pane.icon(card.modelData)
                    color: card.modelData.connected ? FiliTheme.accentColor : FiliTheme.textSecondary
                    size: 20
                }
                Column {
                    width: parent.width - glyph.width - FiliTheme.space2
                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: card.modelData.name || card.modelData.address
                        font.family: FiliTheme.font
                        font.pixelSize: FiliTheme.size
                        color: FiliTheme.text
                    }
                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: pane.state(card.modelData)
                        font.family: FiliTheme.font
                        font.pixelSize: FiliTheme.sizeSmall
                        color: FiliTheme.textSecondary
                    }
                }
            }
            Row {
                spacing: FiliTheme.space2
                FiliButton {
                    visible: card.modelData.paired
                    label: card.modelData.connected ? Fili.tr("Disconnect") : Fili.tr("Connect")
                    enabledState: !pane.busy && pane.powered
                    onClicked: pane.host.set("set-bluetooth-device", (card.modelData.connected ? "disconnect " : "connect ") + card.modelData.address)
                }
                FiliButton {
                    visible: card.modelData.paired
                    label: Fili.tr("Forget")
                    enabledState: !pane.busy
                    onClicked: pane.host.set("set-bluetooth-device", "forget " + card.modelData.address)
                }
                FiliButton {
                    visible: !card.modelData.paired
                    label: Fili.tr("Pair")
                    primary: true
                    enabledState: !pane.busy && pane.powered
                    onClicked: pane.host.set("set-bluetooth-device", "pair " + card.modelData.address)
                }
            }
        }
    }

    PaneSection {
        title: Fili.tr("Bluetooth")
        PaneRow {
            label: pane.available ? (pane.powered ? Fili.tr("Bluetooth is on") : Fili.tr("Bluetooth is off"))
                                  : pane.v && pane.v.failed ? Fili.tr("fili-bt does not answer: the Bluetooth devices cannot be read.")
                                  : Fili.tr("This computer has no Bluetooth controller.")
            active: pane.available
            Row {
                spacing: FiliTheme.space3
                FiliButton {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: pane.powered
                    label: Fili.tr("Search for Devices")
                    iconName: "search"
                    enabledState: !pane.busy
                    onClicked: pane.host.set("set-bluetooth", "scan")
                }
                FiliSwitch {
                    anchors.verticalCenter: parent.verticalCenter
                    label: Fili.tr("Bluetooth")
                    checked: pane.powered
                    switchable: pane.available && !pane.busy
                    onToggled: pane.host.set("set-bluetooth", pane.powered ? "off" : "on")
                }
            }
        }
    }

    PaneSection {
        visible: pane.available
        title: Fili.tr("My Devices")
        Flow {
            width: parent.width
            spacing: FiliTheme.space2
            Repeater {
                model: pane.paired
                DeviceCard {}
            }
        }
        Text {
            width: parent.width
            visible: pane.paired.length === 0
            wrapMode: Text.Wrap
            text: Fili.tr("No device is paired with this computer yet.")
            font.family: FiliTheme.font
            font.pixelSize: FiliTheme.sizeSmall
            color: FiliTheme.textSecondary
        }
    }

    PaneSection {
        visible: pane.powered && pane.around.length > 0
        title: Fili.tr("Devices Around")
        Flow {
            width: parent.width
            spacing: FiliTheme.space2
            Repeater {
                model: pane.around
                DeviceCard {}
            }
        }
    }
}
