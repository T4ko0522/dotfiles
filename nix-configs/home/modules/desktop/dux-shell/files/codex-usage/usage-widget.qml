import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Common
import qs.DCommon.Widgets
import qs.Modules.Plugins

PluginComponent {
    id: root

    readonly property var usage: pluginService?.globalVars[pluginId]?.usage ?? null
    readonly property color amountColor: ({
            low: "#a6e3a1",
            mid: "#f9e2af",
            high: "#fab387",
            critical: "#f38ba8"
        })[usage?.severity] ?? Theme.onSurface

    pillClickAction: () => Quickshell.execDetached(["xdg-open", "https://chatgpt.com/codex/settings/usage"])

    horizontalBarPill: Component {
        Row {
            id: indicator

            spacing: Theme.spacingXS

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: "󰚩"
                color: Theme.onSurface
                font.pixelSize: root.iconSize
            }

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: root.usage?.text ?? "…"
                textFormat: Text.PlainText
                color: root.amountColor
                font.pixelSize: root.textSize
            }

            HoverHandler {
                id: hover
            }

            Loader {
                active: hover.hovered && !!root.usage?.tooltip && !!root.parentScreen

                sourceComponent: PanelWindow {
                    id: tooltip

                    readonly property var below: root.surfaceContext?.screenPoint(indicator, indicator.width / 2, indicator.height)
                    screen: root.parentScreen
                    WlrLayershell.namespace: "dms:codex-usage-tooltip"
                    WlrLayershell.layer: WlrLayer.Overlay
                    WlrLayershell.exclusiveZone: -1
                    color: "transparent"
                    mask: Region {}
                    implicitWidth: tooltipText.width + 24
                    implicitHeight: tooltipText.implicitHeight + 16

                    anchors.top: true
                    anchors.left: true
                    margins.left: Math.max(8, Math.min((screen?.width ?? 440) - implicitWidth - 8, (below?.x ?? 0) - (screen?.x ?? 0) - implicitWidth / 2))
                    margins.top: root.barThickness + Theme.spacingXS

                    Rectangle {
                        anchors.fill: parent
                        radius: Theme.cornerRadiusXS
                        color: Theme.tooltipSurface

                        StyledText {
                            id: tooltipText

                            anchors.centerIn: parent
                            width: Math.min(416, implicitWidth)
                            text: root.usage?.tooltip ?? ""
                            textFormat: Text.PlainText
                            wrapMode: Text.Wrap
                            color: Theme.tooltipText
                            font.pixelSize: Theme.fontSizeSmall
                        }
                    }
                }
            }
        }
    }
}
