import QtQuick
import Quickshell
import "." as Serpantinum

ShellRoot {
    Serpantinum.Main {
        id: pickerHost
        wallpaperOnly: true
        property bool opened: false

        Component.onCompleted: Qt.callLater(() => {
            const output = Quickshell.env("WALLPAPER_WORKSHOP_OUTPUT");
            const screen = Quickshell.screens.find(screen => screen.name === output);
            if (screen) {
                Serpantinum.ShellRouter.open("wallpaper", "", screen);
            } else {
                console.warn("Wallpaper picker output is unavailable:", output);
                Qt.quit();
            }
        })

        onIsVisibleChanged: {
            if (isVisible)
                opened = true;
            else if (opened)
                Qt.quit();
        }
    }
}
