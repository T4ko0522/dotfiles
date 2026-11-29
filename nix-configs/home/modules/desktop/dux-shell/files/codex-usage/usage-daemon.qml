import QtQuick
import Quickshell.Io

QtObject {
    id: root

    required property string pluginId
    required property var pluginService

    function plain(value) {
        return String(value ?? "").replace(/<[^>]*>/g, "").trim();
    }

    function update(output) {
        try {
            const data = JSON.parse(output);
            const text = plain(data.text);
            const tooltip = plain(data.tooltip);
            if (text && tooltip) {
                pluginService.setGlobalVar(pluginId, "usage", {
                    text,
                    tooltip,
                    severity: data.class || ""
                });
            }
        } catch (error) {
            console.warn("Codex usage returned invalid JSON");
        }
    }

    property Timer refreshTimer: Timer {
        interval: 300000
        running: !!root.pluginService
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!root.reader.running)
                root.reader.running = true;
        }
    }

    property Process reader: Process {
        command: ["codexbar", "--remaining", "--icon", "", "--color-low", "#a6e3a1", "--color-mid", "#f9e2af", "--color-high", "#fab387", "--color-critical", "#f38ba8"]
        stdout: StdioCollector {
            onStreamFinished: root.update(text)
        }
    }
}
