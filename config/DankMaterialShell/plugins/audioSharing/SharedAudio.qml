pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Services
import qs.Modules.Plugins
import qs.Modules.ControlCenter
import qs.Modules.ControlCenter.Widgets
import qs.DCommon.Widgets

PluginComponent {
    id: root
    readonly property var routing: pluginService?.getGlobalVar(pluginId, "routing", null)
    ccWidgetIcon: "speaker_group"
    ccWidgetPrimaryText: "Shared Audio"
    ccWidgetIsToggle: false
    ccWidgetIsActive: routing?.active ?? false
    ccWidgetSecondaryText: ccWidgetIsActive ? Object.values(routing.labels).join(" · ") : ""

    ccDetailContent: Component {
        DFlickable {
            id: page
            clip: true
            contentHeight: column.height
            onContentHeightChanged: root.ccDetailHeight = Math.min(contentHeight, 480)
            readonly property var audio: root.routing
            // A draft only lives until the second device is picked or the panel closes.
            property string first: audio?.current ?? ""
            readonly property var chosen: audio?.members.length ? audio.members
                : audio?.device(first) ? [first] : []
            readonly property var available: (audio?.outputs ?? []).map(node => node.name)
            readonly property var names: available.concat(chosen.filter(name => !available.includes(name)))

            function select(next) {
                if (next.length < 2 && !audio.active)
                    first = next[0] ?? "";
                else
                    audio.apply(next);
            }

            Connections {
                target: page.audio ?? null
                function onCurrentChanged() { page.first = page.audio.current; }
            }

            Column {
                id: column
                width: parent.width
                spacing: CcMetrics.detailContentGap

                CcSectionLabel {
                    visible: text !== ""
                    text: page.audio?.errorText ?? ""
                }

                CcGroup {
                    Repeater {
                        // Stable keys let devices disappear without leaving stale Qt delegates.
                        model: ScriptModel { values: page.names }

                        CcListRow {
                            id: row
                            required property string modelData
                            readonly property var device: page.audio?.device(modelData)
                            readonly property bool included: page.chosen.includes(modelData)
                            readonly property var next: included ? page.chosen.filter(name => name !== modelData)
                                : page.chosen.concat(modelData)
                            // Never leave a disconnected device as the only output.
                            clickable: !page.audio?.busy && (next.length !== 1 || page.available.includes(next[0]))
                            title: device ? AudioService.displayName(device) : page.audio?.labels[modelData] ?? modelData
                            subtitle: device ? "" : "Waiting for reconnection"
                            iconName: !device ? "link_off" : modelData.startsWith("bluez_output.") ? "headphones" : AudioService.sinkIcon(device)
                            onClicked: page.select(next)

                            DToggle {
                                hideText: true
                                Accessible.name: row.title
                                checked: row.included
                                enabled: row.clickable
                                onToggled: page.select(row.next)
                            }

                            body: AudioSliderRow {
                                visible: !!row.device && root.ccWidgetIsActive && row.included
                                node: row.device ?? null
                                maxVolume: AudioService.getMaxVolumePercent(node)
                                sliderLabel: row.title
                            }
                        }
                    }
                }
            }
        }
    }
}
