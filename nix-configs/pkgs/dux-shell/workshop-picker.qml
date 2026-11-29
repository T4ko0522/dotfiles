import QtQuick
import Quickshell
import "." as Serpantinum

ShellRoot {
    Serpantinum.Main {
        id: pickerHost
        wallpaperOnly: true
        property bool opened: false

        Component.onCompleted: Qt.callLater(() => Serpantinum.ShellRouter.handleCommand("open", "wallpaper", ""))

        onIsVisibleChanged: {
            if (isVisible)
                opened = true;
            else if (opened)
                Qt.quit();
        }
    }
}
