// Wi-Fi: on or off, the network in use, and the networks around in two columns (a click joins, a known one can be
// forgotten). Reads `fili-net list`; a change runs `fili-net power on|off`, `scan`, `connect SSID`, `disconnect`, `forget
// SSID` (iwd). A secured network never joined opens the network panel of the bar, which asks for its password.
import QtQuick
import Fili.Settings
import Fili.UI

Column {
    id: pane
    property var host
    readonly property var v: host ? host.valuesOf("network") : null
    readonly property bool busy: host ? host.busy : true
    readonly property bool available: v !== null && v.device !== ""
    readonly property bool powered: available && v.powered === true
    readonly property var networks: v && v.networks ? v.networks : []
    readonly property var current: networks.find(n => n.connected) || null
    readonly property var others: networks.filter(n => !n.connected)
    width: parent ? parent.width : 0
    spacing: FiliTheme.space5

    function join(n) {
        if (n.known || n.security === "open")
            host.set("set-wifi", "connect " + n.ssid);
        else
            host.set("set-wifi", "join");
    }
    function detail(n) {
        const s = n.connected ? Fili.tr("Connected") : n.known ? Fili.tr("Known") : n.security === "open" ? Fili.tr("Open") : Fili.tr("Secured");
        return s + " · " + Fili.tr("Signal %1 %").replace("%1", n.signal);
    }

    PaneSection {
        title: Fili.tr("Wi-Fi")
        PaneRow {
            label: !pane.available ? (pane.v && pane.v.failed ? Fili.tr("fili-net does not answer: the networks cannot be read.")
                                                   : Fili.tr("This computer has no Wi-Fi, or iwd is not running."))
                 : pane.current ? Fili.tr("Connected to %1").replace("%1", pane.current.ssid)
                 : pane.powered ? Fili.tr("Not connected") : Fili.tr("Wi-Fi is off")
            note: pane.current ? pane.detail(pane.current) : ""
            active: pane.available
            Row {
                spacing: FiliTheme.space3
                FiliButton {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: pane.current !== null
                    label: Fili.tr("Disconnect")
                    enabledState: !pane.busy
                    onClicked: pane.host.set("set-wifi", "disconnect")
                }
                FiliSwitch {
                    anchors.verticalCenter: parent.verticalCenter
                    label: Fili.tr("Wi-Fi")
                    checked: pane.powered
                    switchable: pane.available && !pane.busy
                    onToggled: pane.host.set("set-wifi", pane.powered ? "off" : "on")
                }
            }
        }
    }

    PaneSection {
        visible: pane.powered
        title: Fili.tr("Networks Around")
        Flow {
            width: parent.width
            spacing: FiliTheme.space2
            Repeater {
                model: pane.others
                Rectangle {
                    id: net
                    required property var modelData
                    width: (pane.width - FiliTheme.space2) / 2
                    height: FiliTheme.rowHeight + FiliTheme.space3
                    radius: FiliTheme.radiusControl
                    color: area.containsMouse ? FiliTheme.surfaceHover : FiliTheme.surface
                    border.width: FiliTheme.borderWidth
                    border.color: FiliTheme.border
                    activeFocusOnTab: true
                    Accessible.role: Accessible.Button
                    Accessible.name: modelData.ssid
                    Keys.onReturnPressed: pane.join(modelData)
                    Keys.onSpacePressed: pane.join(modelData)
                    FocusRing { target: net }
                    FiliIcon {
                        id: bars
                        x: FiliTheme.space3
                        anchors.verticalCenter: parent.verticalCenter
                        name: net.modelData.security === "open" ? "wifi" : "lock"
                        color: FiliTheme.textSecondary
                        size: 16
                    }
                    Column {
                        anchors { left: bars.right; leftMargin: FiliTheme.space2; right: forget.left; rightMargin: FiliTheme.space1; verticalCenter: parent.verticalCenter }
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: net.modelData.ssid
                            font.family: FiliTheme.font
                            font.pixelSize: FiliTheme.size
                            color: FiliTheme.text
                        }
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: pane.detail(net.modelData)
                            font.family: FiliTheme.font
                            font.pixelSize: FiliTheme.sizeSmall
                            color: FiliTheme.textSecondary
                        }
                    }
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: !pane.busy
                        cursorShape: Qt.PointingHandCursor
                        onClicked: pane.join(net.modelData)
                    }
                    FiliIconButton {
                        id: forget
                        anchors { right: parent.right; rightMargin: FiliTheme.space2; verticalCenter: parent.verticalCenter }
                        visible: net.modelData.known
                        width: visible ? implicitWidth : 0
                        name: "trash-2"
                        tip: Fili.tr("Forget this network")
                        enabledState: !pane.busy
                        onClicked: pane.host.set("set-wifi", "forget " + net.modelData.ssid)
                    }
                }
            }
        }
        Row {
            spacing: FiliTheme.space2
            FiliButton {
                label: Fili.tr("Search Again")
                iconName: "refresh"
                enabledState: !pane.busy
                onClicked: pane.host.set("set-wifi", "scan")
            }
            FiliButton {
                label: Fili.tr("Other Network…")
                enabledState: !pane.busy
                onClicked: pane.host.set("set-wifi", "join")
            }
        }
    }
}
