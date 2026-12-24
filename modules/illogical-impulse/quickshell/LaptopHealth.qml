pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Suhu dan kondisi baterai dari program C++ laptop-health.
 * level: 0 normal, 1 panas (ikon bar merah), 2 kritis (ditambah notifikasi).
 */
Singleton {
    id: root
    property var cpu: null
    property var gpu: null
    property var ssd: null
    property var wifi: null
    property var batteryHealth: null
    property var batteryCycles: null
    property int level: 0
    property string source: ""

    readonly property bool available: cpu !== null
    // Yang tampil di bar: CPU, kecuali SSD yang sedang bermasalah.
    readonly property real barTemperature: (source === "ssd" ? ssd : cpu) ?? 0

    readonly property int notifyCooldown: 5 * 60 * 1000
    property double lastNotified: 0

    function formatTemperature(value) {
        return value === null ? "--" : `${Math.round(value)}°C`;
    }

    function update(line) {
        let data;
        try {
            data = JSON.parse(line);
        } catch (e) {
            console.warn("[LaptopHealth] Invalid data:", line);
            return;
        }
        cpu = data.cpu;
        gpu = data.gpu;
        ssd = data.ssd;
        wifi = data.wifi;
        batteryHealth = data.batteryHealth;
        batteryCycles = data.batteryCycles;
        source = data.source;
        level = data.level;
    }

    onLevelChanged: {
        if (level < 2 || Date.now() - lastNotified < notifyCooldown) return;
        lastNotified = Date.now();
        Quickshell.execDetached([
            "notify-send",
            `Suhu ${source.toUpperCase()} kritis: ${formatTemperature(barTemperature)}`,
            "Tutup aplikasi berat dan pastikan ventilasi laptop tidak tertutup",
            "-u", "critical",
            "-a", "Shell",
            "--hint=int:transient:1",
        ]);
    }

    Process {
        id: monitor
        command: ["@laptopHealth@", "--interval", "2"]
        running: true
        stdout: SplitParser {
            onRead: line => root.update(line)
        }
        onExited: {
            root.cpu = null;
            root.level = 0;
            restartTimer.start();
        }
    }

    Timer {
        id: restartTimer
        interval: 5000
        onTriggered: monitor.running = true
    }
}
