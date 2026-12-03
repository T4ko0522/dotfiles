import QtQuick
import qs.Common
import qs.Modules.DDash
import qs.Modules.DDash.Serpantinum.media as SerpMedia
import qs.Modules.Plugins

DashTabComponent {
    id: root

    focusTarget: content.item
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
