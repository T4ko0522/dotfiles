import QtQuick
import qs.Common
import "Serpantinum/media" as SerpMedia

Item {
    id: root

    property string entryId: "equalizer"
    property bool live: Window.window?.visible ?? false
    readonly property Item focusTarget: content.item
    implicitWidth: DashMetrics.contentWidthFor(SettingsData.showWeekNumber, DashMetrics.panelColumnsFor(entryId))
    implicitHeight: 315

    Loader {
        id: content
        active: root.live
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: Math.min(parent.width, 780)
        height: root.implicitHeight
        sourceComponent: SerpMedia.MusicPopup { visible: true }
    }
}
