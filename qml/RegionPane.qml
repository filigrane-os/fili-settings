// Region: how dates, numbers and money are written, the time zone and the clock. Reads `fili-region get|list|zone|zones|
// time`; a change runs `fili-region set CODE|language`, `zone-set ZONE`, `auto on|off`, `ntp on|off` or
// `time-set "YYYY-MM-DD HH:MM"`. The time zone and the date ask for the administrator password (polkit).
import QtQuick
import Fili.Settings
import Fili.UI

Column {
    id: pane
    property var host
    readonly property var v: host ? host.valuesOf("region") : null
    readonly property bool busy: host ? host.busy : true
    readonly property var formats: v && v.formats ? v.formats : []
    readonly property var zones: v && v.zones ? v.zones : []
    readonly property var time: v && v.time ? v.time : null
    readonly property bool ntp: time !== null && time.ntp
    width: parent ? parent.width : 0
    spacing: FiliTheme.space5

    function nameOf(code) {
        const l = Qt.locale(code);
        const n = l.nativeLanguageName;
        return n.length > 0 ? n.charAt(0).toUpperCase() + n.slice(1) + " (" + l.nativeCountryName + ")" : code;
    }
    // The zones whose name, country code or place holds every word typed, the first 8
    function matching(text) {
        const words = text.toLowerCase().split(/\s+/).filter(w => w !== "");
        if (words.length === 0)
            return [];
        return zones.filter(z => {
            const hay = (z.id + " " + z.country + " " + z.place).toLowerCase().replace(/_/g, " ");
            return words.every(w => hay.indexOf(w) >= 0);
        }).slice(0, 8).map(z => ({ label: z.id.replace(/_/g, " "), detail: z.country, value: z.id }));
    }
    function pad(n) { return n < 10 ? "0" + n : "" + n; }

    component Note: Text {
        width: parent.width
        wrapMode: Text.Wrap
        font.family: FiliTheme.font
        font.pixelSize: FiliTheme.sizeSmall
        color: FiliTheme.textSecondary
    }

    PaneSection {
        title: Fili.tr("Formats")
        PaneRow {
            label: Fili.tr("Region")
            note: Fili.tr("How dates, numbers, money and units are written, whatever the language of the desktop.")
            FiliSelect {
                width: 220
                model: [{ label: Fili.tr("Same as the language"), value: "language" }].concat(pane.formats.map(f => ({ label: pane.nameOf(f.code), value: f.code })))
                current: (pane.formats.find(f => f.current) || { code: "language" }).code
                enabledState: !pane.busy && pane.v !== null
                onPicked: value => pane.host.set("set-format", value)
            }
        }
        Note {
            readonly property var loc: Qt.locale((pane.formats.find(f => f.current) || { code: "" }).code)
            text: Fili.tr("Example: %1 · %2").replace("%1", loc.toString(new Date(), "dddd d MMMM yyyy, HH:mm")).replace("%2", loc.toString(1234567.89, "f", 2))
            elide: Text.ElideRight
            wrapMode: Text.NoWrap
        }
    }

    PaneSection {
        title: Fili.tr("Time Zone")
        PaneRow {
            id: autoZone
            label: Fili.tr("Set the time zone automatically")
            note: Fili.tr("Follows the network when you travel: your public IP address is sent to ipinfo.io.")
            active: pane.time !== null
            FiliSwitch {
                label: autoZone.label
                checked: pane.time !== null && pane.time.auto_zone
                switchable: !pane.busy && pane.time !== null
                onToggled: pane.host.set("set-auto-timezone", checked ? "off" : "on")
            }
        }
        PaneRow {
            label: Fili.tr("Time zone")
            note: pane.v && pane.v.zone ? pane.v.zone.replace(/_/g, " ") : ""
            active: pane.time !== null && !pane.time.auto_zone
            FiliTextField {
                id: zoneField
                width: 220
                placeholder: Fili.tr("Search a city or a country code")
                enabledState: !pane.busy && pane.time !== null && !pane.time.auto_zone
                clearable: true
                onTextEdited: suggestions = pane.matching(text)
                onSuggestionPicked: item => { pane.host.set("set-timezone", item.value); text = ""; suggestions = []; }
                onAccepted: {
                    const z = pane.matching(text);
                    if (z.length === 1) {
                        pane.host.set("set-timezone", z[0].value);
                        text = "";
                        suggestions = [];
                    }
                }
            }
        }
    }

    PaneSection {
        title: Fili.tr("Date and Time")
        PaneRow {
            id: ntpRow
            label: Fili.tr("Set the date and time automatically")
            note: pane.time !== null && !pane.time.ntp_available ? Fili.tr("Network time needs chrony, which is not installed.") : Fili.tr("Network time servers keep the clock right.")
            active: pane.time !== null && pane.time.ntp_available
            FiliSwitch {
                label: ntpRow.label
                checked: pane.ntp
                switchable: !pane.busy && pane.time !== null && pane.time.ntp_available
                onToggled: pane.host.set("set-network-time", pane.ntp ? "off" : "on")
            }
        }
        // Set by hand once network time is off
        PaneRow {
            label: Fili.tr("Date and time")
            active: pane.time !== null && !pane.ntp
            Row {
                spacing: FiliTheme.space2
                readonly property bool valid: /^\d{4}-\d{2}-\d{2}$/.test(dateField.text.trim()) && /^\d{1,2}:\d{2}$/.test(timeField.text.trim())
                function now() {
                    const d = new Date();
                    dateField.text = d.getFullYear() + "-" + pane.pad(d.getMonth() + 1) + "-" + pane.pad(d.getDate());
                    timeField.text = pane.pad(d.getHours()) + ":" + pane.pad(d.getMinutes());
                }
                Component.onCompleted: now()
                FiliTextField { id: dateField; width: 110; placeholder: Fili.tr("YYYY-MM-DD"); enabledState: !pane.busy && !pane.ntp }
                FiliTextField { id: timeField; width: 70; placeholder: Fili.tr("HH:MM"); enabledState: !pane.busy && !pane.ntp }
                FiliButton {
                    anchors.verticalCenter: parent.verticalCenter
                    label: Fili.tr("Set")
                    enabledState: !pane.busy && pane.time !== null && !pane.ntp && parent.valid
                    onClicked: {
                        const t = timeField.text.trim();
                        pane.host.set("set-date-time", dateField.text.trim() + " " + (t.length === 4 ? "0" + t : t));
                    }
                }
            }
        }
    }
}
