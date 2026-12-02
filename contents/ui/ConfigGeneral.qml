import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Kirigami.FormLayout {
    id: page

    property alias cfg_showDataUsage: showDataUsageCheck.checked
    property alias cfg_showSeparateSpeeds: showSeparateSpeedsCheck.checked
    property alias cfg_onlyCurrentSpeed: onlyCurrentSpeedCheck.checked
    property alias cfg_showIcons: showIconsCheck.checked
    property alias cfg_updateInterval: updateIntervalSpin.value
    property int cfg_saveIntervalMinutes: 15

    QQC2.CheckBox {
        id: onlyCurrentSpeedCheck
        Kirigami.FormData.label: "Only show current speed:"
        text: "(hides data usage total, regardless of the setting below)"
        onCheckedChanged: if (checked) showDataUsageCheck.checked = false
    }

    QQC2.CheckBox {
        id: showDataUsageCheck
        Kirigami.FormData.label: "Show Data Usage:"
        text: "(since midnight)"
        enabled: !onlyCurrentSpeedCheck.checked
    }

    QQC2.CheckBox {
        id: showSeparateSpeedsCheck
        Kirigami.FormData.label: "Show Upload and Download speeds separately:"
        text: ""
    }

    QQC2.CheckBox {
        id: showIconsCheck
        Kirigami.FormData.label: "Show Upload/Download icons:"
        text: "(the \u2191 \u2193 / \u21C5 arrows)"
    }

    QQC2.SpinBox {
        id: updateIntervalSpin
        Kirigami.FormData.label: "Update interval (ms):"
        from: 500
        to: 10000
        stepSize: 500
    }

    QQC2.ComboBox {
        id: saveIntervalCombo
        Kirigami.FormData.label: "Save data usage totals:"
        textRole: "text"
        valueRole: "value"
        model: [
            { text: "Off \u2014 don't track or save usage", value: 0 },
            { text: "Every 5 minutes", value: 5 },
            { text: "Every 10 minutes", value: 10 },
            { text: "Every 15 minutes (default)", value: 15 }
        ]
        currentIndex: indexOfValue(cfg_saveIntervalMinutes)
        onActivated: cfg_saveIntervalMinutes = currentValue
    }

    QQC2.Label {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        font.italic: true
        text: {
            switch (saveIntervalCombo.currentValue) {
            case 0:
                return "Totals are kept in memory only: this widget writes nothing to disk, and the usage resets when Plasma restarts.";
            case 5:
                return "\u2248288 saves/day, \u22485.8 MB/day.";
            case 10:
                return "\u2248144 saves/day, \u22482.9 MB/day.";
            default:
                return "\u224896 saves/day, \u22481.9 MB/day.";
            }
        }
    }

    QQC2.Label {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        font.italic: true
        font.pointSize: font.pointSize - 1
        opacity: 0.8
        text: "Each save rewrites Plasma's shared panel layout file (~20 KB). Totals are not saved at logout; the periodic save is the persistence point, so a crash loses at most the last interval of usage."
    }

    Kirigami.Separator {
        Kirigami.FormData.isSection: true
    }

    RowLayout {
        Kirigami.FormData.label: "Data Usage:"

        QQC2.Button {
            text: "Reset Data Usage"
            icon.name: "edit-clear-history"
            onClicked: {
                plasmoid.configuration.totalDownload = 0;
                plasmoid.configuration.totalUpload = 0;
            }
        }
    }

    QQC2.Label {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        font.italic: true
        text: "Note: unlike the GNOME Shell top bar, KDE panel widgets can be freely dragged to any position " +
              "(left, center, or right) directly in the panel while in Edit Mode, so there is no separate " +
              "'left side' toggle here."
    }
}
