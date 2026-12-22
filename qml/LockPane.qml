// Lock Screen: the other ways than the password to unlock fili-lock. Reads `fili-lock-auth status`; a change runs
// `fili-lock-auth enable|disable sign|fingerprint` or `sign clear`. Drawing a sign and adding a finger need the dot grid
// and the reader of the shell: the buttons open its lock screen setup (`fili-shell lock-setup`). The password always works.
import QtQuick
import Fili.Settings
import Fili.UI

Column {
    id: pane
    property var host
    readonly property var v: host ? host.valuesOf("lock") : null
    readonly property bool busy: host ? host.busy : true
    readonly property var st: v && v.status && v.status.sign ? v.status : null
    width: parent ? parent.width : 0
    spacing: FiliTheme.space5

    component Note: Text {
        width: parent.width
        wrapMode: Text.Wrap
        font.family: FiliTheme.font
        font.pixelSize: FiliTheme.sizeSmall
        color: FiliTheme.textSecondary
    }

    Note { text: Fili.tr("The password always works, and is the only way after a restart, after too many failed attempts, and 48 hours after you last typed it.") }
    Note {
        visible: pane.st !== null && pane.st.password !== "" && (pane.st.sign.enabled || pane.st.fingerprint.enabled)
        color: FiliTheme.warning
        text: !pane.st ? "" : pane.st.password === "restart" ? Fili.tr("Not active yet: unlock once with your password after this restart.")
            : pane.st.password === "failures" ? Fili.tr("Paused after too many failed attempts: unlock once with your password.")
            : Fili.tr("Paused: your password was not typed for 48 hours. Unlock once with it.")
    }
    Note {
        visible: pane.v !== null && pane.st === null
        text: Fili.tr("fili-lock-auth does not answer: the lock screen cannot be set from here.")
        color: FiliTheme.warning
    }
    PaneSection {
        title: Fili.tr("Sign")
        visible: pane.st !== null
        PaneRow {
            id: signRow
            label: Fili.tr("Unlock with a sign")
            note: pane.st && pane.st.sign.set ? Fili.tr("A sign joins at least 4 of 9 dots. It is easier to guess than a password.")
                : Fili.tr("No sign yet: draw one first.")
            active: pane.st !== null && pane.st.sign.set
            FiliSwitch {
                label: signRow.label
                checked: pane.st !== null && pane.st.sign.enabled
                switchable: !pane.busy && pane.st !== null && pane.st.sign.set
                onToggled: pane.host.set("set-unlock-sign", checked ? "off" : "on")
            }
        }
        PaneRow {
            label: pane.st && pane.st.sign.set ? Fili.tr("Draw another sign") : Fili.tr("Draw a sign")
            FiliButton {
                objectName: "draw-sign"
                label: Fili.tr("Draw…")
                enabledState: !pane.busy
                onClicked: pane.host.set("set-lock-setup", "yes")
            }
        }
        PaneRow {
            visible: pane.st !== null && pane.st.sign.set
            label: Fili.tr("Remove the sign")
            FiliButton {
                label: Fili.tr("Remove")
                enabledState: !pane.busy
                onClicked: pane.host.set("set-sign-clear", "yes")
            }
        }
    }
    PaneSection {
        title: Fili.tr("Fingerprint")
        visible: pane.st !== null
        PaneRow {
            id: fingerRow
            label: Fili.tr("Unlock with a fingerprint")
            note: !pane.v || !pane.v.fprintd ? Fili.tr("Fingerprint support is not installed. With a reader, install fprintd.")
                : Fili.tr("Add a finger before you turn this on.")
            active: pane.v !== null && pane.v.fprintd
            FiliSwitch {
                label: fingerRow.label
                checked: pane.st !== null && pane.st.fingerprint.enabled
                switchable: !pane.busy && pane.v !== null && pane.v.fprintd
                onToggled: pane.host.set("set-unlock-fingerprint", checked ? "off" : "on")
            }
        }
        PaneRow {
            visible: pane.v !== null && pane.v.fprintd
            label: Fili.tr("Add a finger")
            FiliButton {
                objectName: "add-finger"
                label: Fili.tr("Add…")
                enabledState: !pane.busy
                onClicked: pane.host.set("set-lock-setup", "yes")
            }
        }
    }
}
