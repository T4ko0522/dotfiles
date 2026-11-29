import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    id: root

    IpcHandler {
        target: "serpantinum-volume"

        function toggle(): void {
            window.visible = !window.visible;
        }

        function status(): bool {
            return window.visible;
        }
    }

    FloatingWindow {
        id: window

        title: "Serpantinum — Audio"
        implicitWidth: 520
        implicitHeight: 560
        color: "#1e1e2e"
        visible: false

        Shortcut {
            sequence: "Escape"
            onActivated: window.visible = false
        }

        Loader {
            id: content

            anchors.fill: parent
            active: window.visible
            source: "file://" + Quickshell.env("SERPANTINUM_VOLUME_COMPONENT")
            onLoaded: item.visible = true
        }

        Connections {
            target: content.item
            function onDismissRequested() {
                window.visible = false;
            }
        }
    }
}
