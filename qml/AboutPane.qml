// About this computer: what `fili-about` says (Filigrane, the system, the machine), to read or copy. Nothing to change.
import QtQuick
import Fili.Settings
import Fili.UI

Column {
    id: pane
    property var host
    readonly property var v: host ? host.valuesOf("about") : null
    readonly property var sections: v && v.sections ? v.sections : []
    width: parent ? parent.width : 0
    spacing: FiliTheme.space5

    // The names fili-about gives, translated here (fili-about writes English)
    readonly property var names: ({
        "Filigrane": Fili.tr("Filigrane"), "System": Fili.tr("System"), "Machine": Fili.tr("Machine"),
        "Version": Fili.tr("Version"), "Personal layer": Fili.tr("Personal layer"), "AI agent": Fili.tr("AI agent"),
        "OS": Fili.tr("OS"), "Kernel": Fili.tr("Kernel"), "Init": Fili.tr("Init"), "Packages": Fili.tr("Packages"),
        "Compositor": Fili.tr("Compositor"), "Shell": Fili.tr("Shell"), "Uptime": Fili.tr("Uptime"), "Model": Fili.tr("Model"),
        "Processor": Fili.tr("Processor"), "Graphics": Fili.tr("Graphics"), "Memory": Fili.tr("Memory"), "Disk /": Fili.tr("Disk /"),
        "Displays": Fili.tr("Displays"), "Battery": Fili.tr("Battery")
    })
    function nameOf(n) { return names[n] !== undefined ? names[n] : n; }

    Text {
        visible: pane.v !== null && pane.sections.length === 0
        width: parent.width
        wrapMode: Text.Wrap
        text: Fili.tr("fili-about does not answer.")
        font.family: FiliTheme.font
        font.pixelSize: FiliTheme.sizeSmall
        color: FiliTheme.warning
    }
    // The stacked logo of FILIGRANE (brand/, in the binary: the pane looks the same where the distribution's files are not
    // linked), light or dark like the About window of the shell, then the motto and the name of the computer
    Column {
        width: parent.width
        spacing: FiliTheme.space2
        Image {
            anchors.horizontalCenter: parent.horizontalCenter
            source: "qrc:/qt/qml/Fili/Settings/brand/filigrane-empile-" + (FiliTheme.light ? "clair" : "sombre") + ".svg"
            sourceSize.width: 150
            fillMode: Image.PreserveAspectFit
            Accessible.role: Accessible.Graphic
            Accessible.name: "FILIGRANE"
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: Fili.tr("The OS that stays out of the way") + (pane.v && pane.v.host ? "  ·  " + pane.v.host : "")
            font.family: FiliTheme.font
            font.pixelSize: FiliTheme.size
            font.weight: Font.Light
            color: FiliTheme.textSecondary
        }
    }
    Repeater {
        model: pane.sections
        PaneSection {
            id: section
            required property var modelData
            title: pane.nameOf(modelData.name)
            Repeater {
                model: section.modelData.rows
                // The name in a column of a third of the width, the value beside it, wrapping and selectable
                Item {
                    id: row
                    required property var modelData
                    width: section.width
                    height: Math.max(key.implicitHeight, value.implicitHeight)
                    Text {
                        id: key
                        width: Math.round(row.width / 3) - FiliTheme.space3
                        elide: Text.ElideRight
                        text: pane.nameOf(row.modelData[0])
                        font.family: FiliTheme.font
                        font.pixelSize: FiliTheme.size
                        color: FiliTheme.textSecondary
                    }
                    TextEdit {
                        id: value
                        x: Math.round(row.width / 3)
                        width: row.width - x
                        readOnly: true
                        selectByMouse: true
                        wrapMode: Text.Wrap
                        text: row.modelData[1]
                        font.family: FiliTheme.font
                        font.pixelSize: FiliTheme.size
                        color: FiliTheme.text
                        selectionColor: FiliTheme.selection
                        selectedTextColor: FiliTheme.text
                    }
                }
            }
        }
    }
}
