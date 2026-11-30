import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root

    property var images: ({})

    FileView {
        path: Quickshell.env("WALLPAPER_BACKDROP_CACHE") + "/outputs.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.images = JSON.parse(text())
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData
            readonly property string imagePath: root.images[modelData.name] ?? ""

            screen: modelData
            visible: backdrop.status === Image.Ready
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            mask: Region {}
            WlrLayershell.namespace: "wallpaper-engine:overview-backdrop"
            WlrLayershell.layer: WlrLayer.Background

            anchors {
                top: true
                right: true
                bottom: true
                left: true
            }

            Image {
                id: backdrop
                anchors.fill: parent
                source: imagePath ? "file://" + imagePath : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: false
            }

            MultiEffect {
                anchors.fill: parent
                source: backdrop
                autoPaddingEnabled: false
                blurEnabled: true
                blurMax: 48
                blur: 0.85
            }
        }
    }
}
