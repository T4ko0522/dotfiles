import QtQuick
import Quickshell
import "." as Serpantinum

ShellRoot {
    Serpantinum.WidgetRedactor {}

    Variants {
        model: Quickshell.screens

        delegate: Serpantinum.WidgetLoader {
            required property var modelData

            screen: modelData
            monitorName: modelData.name
        }
    }
}
