import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    // ---- config shortcuts ----
    readonly property bool showDataUsage: Plasmoid.configuration.showDataUsage
    readonly property bool showSeparateSpeeds: Plasmoid.configuration.showSeparateSpeeds
    readonly property bool onlyCurrentSpeed: Plasmoid.configuration.onlyCurrentSpeed
    readonly property bool showIcons: Plasmoid.configuration.showIcons
    readonly property int updateInterval: Plasmoid.configuration.updateInterval
    // how often the running totals are persisted to config, in minutes (0 = don't track at all)
    readonly property int saveIntervalMinutes: Plasmoid.configuration.saveIntervalMinutes
    readonly property bool trackUsage: saveIntervalMinutes > 0

    // ---- live state ----
    property real downloadSpeed: 0   // bytes/sec
    property real uploadSpeed: 0     // bytes/sec
    property real totalDownload: Plasmoid.configuration.totalDownload
    property real totalUpload: Plasmoid.configuration.totalUpload

    property real lastRx: -1
    property real lastTx: -1
    property real lastTimestamp: 0

    Plasmoid.icon: "network-wired"
    preferredRepresentation: compactRepresentation
    Plasmoid.constraintHints: Plasmoid.CanFillArea

    // ---- read /proc/net/dev via the executable data engine ----
    P5Support.DataSource {
        id: netDev
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName, data) => {
            disconnectSource(sourceName);
            const stdout = data["stdout"];
            if (stdout) parseNetDev(stdout);
        }
        function exec(cmd) {
            connectSource(cmd);
        }
    }

    Timer {
        interval: root.updateInterval
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: netDev.exec("cat /proc/net/dev")
    }

    // check once a minute whether we've crossed midnight, to reset counters
    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: checkMidnightReset()
    }

    // persist the running totals periodically: each write to Plasmoid.configuration rewrites the whole shared applets config file
    Timer {
        interval: root.saveIntervalMinutes * 60000
        running: root.trackUsage
        repeat: true
        onTriggered: saveDataUsage()
    }

    Component.onCompleted: checkMidnightReset()
    Component.onDestruction: saveDataUsage()

    function checkMidnightReset() {
        if (!root.trackUsage) {
            return;
        }
        const today = Qt.formatDate(new Date(), "yyyy-MM-dd");
        if (Plasmoid.configuration.lastResetDate !== today) {
            resetDataUsage();
            Plasmoid.configuration.lastResetDate = today;
        }
    }

    function resetDataUsage() {
        totalDownload = 0;
        totalUpload = 0;
        Plasmoid.configuration.totalDownload = 0;
        Plasmoid.configuration.totalUpload = 0;
    }

    // only touches the config when a total actually changed
    function saveDataUsage() {
        if (Plasmoid.configuration.totalDownload !== totalDownload) {
            Plasmoid.configuration.totalDownload = totalDownload;
        }
        if (Plasmoid.configuration.totalUpload !== totalUpload) {
            Plasmoid.configuration.totalUpload = totalUpload;
        }
    }

    function parseNetDev(output) {
        const lines = output.split("\n");
        let rx = 0, tx = 0;
        // skip the two header lines of /proc/net/dev
        for (let i = 2; i < lines.length; i++) {
            const line = lines[i].trim();
            if (!line) continue;
            const parts = line.split(":");
            if (parts.length < 2) continue;
            const iface = parts[0].trim();
            // ignore loopback and virtual interfaces so numbers reflect real traffic
            if (iface === "lo" || iface.startsWith("docker") || iface.startsWith("veth") ||
                iface.startsWith("br-") || iface.startsWith("virbr") || iface.startsWith("tun") ||
                iface.startsWith("tap")) {
                continue;
            }
            const fields = parts[1].trim().split(/\s+/);
            if (fields.length < 9) continue;
            rx += parseFloat(fields[0]); // bytes received
            tx += parseFloat(fields[8]); // bytes transmitted
        }

        const now = Date.now();
        if (lastRx >= 0 && lastTx >= 0) {
            const dt = (now - lastTimestamp) / 1000;
            const drx = rx - lastRx;
            const dtx = tx - lastTx;
            // guard against counter resets (e.g. interface reset, suspend/resume)
            if (dt > 0 && drx >= 0 && dtx >= 0) {
                downloadSpeed = drx / dt;
                uploadSpeed = dtx / dt;
                if (root.trackUsage) {
                    totalDownload += drx;
                    totalUpload += dtx;
                }
            }
        }
        lastRx = rx;
        lastTx = tx;
        lastTimestamp = now;
    }

    // ---- formatting helpers (base-1024, matches K / M / G style) ----
    // Numbers are padded to a fixed width so the panel doesn't push neighboring
    // widgets left/right every time a digit count changes.
    function formatRate(bytesPerSec) {
        return formatBytes(bytesPerSec);
    }

    function formatBytes(bytes) {
        const kb = bytes / 1024;
        let value, unit;
        if (kb < 1024) {
            value = kb; unit = "K";
        } else if (kb / 1024 < 1024) {
            value = kb / 1024; unit = "M";
        } else {
            value = kb / 1024 / 1024; unit = "G";
        }
        // 6 chars covers "  0.82" through "999.99"; right-aligned so the
        // decimal point stays in the same column as the value grows/shrinks.
        return value.toFixed(2).padStart(6, "\u2007") + unit;
    }

    function displayText() {
        let text;
        if (showSeparateSpeeds) {
            text = (showIcons ? "\u2191 " : "") + formatRate(uploadSpeed) +
                   "  " + (showIcons ? "\u2193 " : "") + formatRate(downloadSpeed);
        } else {
            text = (showIcons ? "\u21C5 " : "") + formatRate(uploadSpeed + downloadSpeed);
        }
        if (showDataUsage && !onlyCurrentSpeed && trackUsage) {
            text += "  = " + formatBytes(totalUpload + totalDownload);
        }
        return text;
    }

    // ---- compact (panel) representation: the text shown directly in the panel ----
    compactRepresentation: MouseArea {
        id: compactRoot
        Layout.minimumWidth: label.implicitWidth + Kirigami.Units.smallSpacing * 2
        Layout.minimumHeight: label.implicitHeight
        Layout.fillHeight: true
        hoverEnabled: true
        onClicked: root.expanded = !root.expanded

        PlasmaComponents3.Label {
            id: label
            anchors.centerIn: parent
            text: root.displayText()
            font.family: "monospace"
            font.pointSize: Kirigami.Theme.smallFont.pointSize
        }
    }

    // ---- full representation: popup with a bit more detail + quick reset ----
    fullRepresentation: PlasmaExtras.Representation {
        Layout.minimumWidth: Kirigami.Units.gridUnit * 16
        Layout.minimumHeight: Kirigami.Units.gridUnit * 10

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Kirigami.Units.largeSpacing
            spacing: Kirigami.Units.largeSpacing

            Kirigami.Heading {
                level: 2
                text: "Internet Speed Monitor"
            }

            // center the stats block vertically in whatever height the popup has
            Item { Layout.fillHeight: true }

            GridLayout {
                columns: 2
                columnSpacing: Kirigami.Units.largeSpacing
                rowSpacing: Kirigami.Units.smallSpacing * 2
                Layout.alignment: Qt.AlignHCenter

                PlasmaComponents3.Label { text: "Download speed:"; font.pointSize: 11 }
                PlasmaComponents3.Label {
                    text: root.formatRate(root.downloadSpeed) + "/s"
                    font.pointSize: 11
                    font.bold: true
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignRight
                }

                PlasmaComponents3.Label { text: "Upload speed:"; font.pointSize: 11 }
                PlasmaComponents3.Label {
                    text: root.formatRate(root.uploadSpeed) + "/s"
                    font.pointSize: 11
                    font.bold: true
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignRight
                }

                Kirigami.Separator { Layout.columnSpan: 2; Layout.fillWidth: true }

                PlasmaComponents3.Label { visible: root.trackUsage; text: "Downloaded (since midnight):" }
                PlasmaComponents3.Label {
                    visible: root.trackUsage
                    text: root.formatBytes(root.totalDownload)
                    font.bold: true
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignRight
                }

                PlasmaComponents3.Label { visible: root.trackUsage; text: "Uploaded (since midnight):" }
                PlasmaComponents3.Label {
                    visible: root.trackUsage
                    text: root.formatBytes(root.totalUpload)
                    font.bold: true
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignRight
                }

                PlasmaComponents3.Label { visible: root.trackUsage; text: "Total data usage:" }
                PlasmaComponents3.Label {
                    visible: root.trackUsage
                    text: root.formatBytes(root.totalDownload + root.totalUpload)
                    font.bold: true
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignRight
                }

                PlasmaComponents3.Label {
                    visible: !root.trackUsage
                    Layout.columnSpan: 2
                    Layout.fillWidth: true
                    opacity: 0.7
                    text: "Data usage tracking is off — totals are not counted or saved."
                }
            }

            Item { Layout.fillHeight: true }

            PlasmaComponents3.Button {
                visible: root.trackUsage
                text: "Reset Data Usage"
                icon.name: "edit-clear-history"
                Layout.alignment: Qt.AlignRight
                onClicked: root.resetDataUsage()
            }
        }
    }
}
