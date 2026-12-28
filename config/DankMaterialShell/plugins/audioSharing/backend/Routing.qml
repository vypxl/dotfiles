pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Services

// One instance owns the PipeWire client across all panels and screens.
Item {
    id: root
    property string pluginId
    property var pluginService
    Component.onCompleted: pluginService?.setGlobalVar(pluginId, "routing", root)
    Component.onDestruction: client.running = false

    readonly property string sinkName: "dms_shared_audio"
    readonly property string prefix: "output." + sinkName + "_"
    readonly property var outputs: AudioService.getAvailableSinks().filter(node =>
        !node.isStream && node.name !== sinkName && String(node.properties?.["node.virtual"]) !== "true")
    readonly property var group: AudioService.pipewireNodes.find(node => node?.name === sinkName)
    readonly property var routes: AudioService.pipewireNodes.filter(node => node?.name?.startsWith(prefix))
        .map(node => node.name.slice(prefix.length))
    readonly property string current: AudioService.sink?.name ?? ""
    readonly property bool active: current === sinkName
    readonly property bool busy: sync.running
    // Keep the display name available while a selected device is disconnected.
    property var labels: ({})
    readonly property var members: Object.keys(labels)
    property string errorText: ""

    function device(name) {
        return outputs.find(node => node?.name === name);
    }

    function apply(names) {
        if (busy)
            return;
        errorText = "";
        if (names.length === 1) {
            // Wait for DMS to switch before tearing down the virtual output.
            AudioService.setSink(device(names[0]));
            return;
        }
        const next = {};
        for (const name of names)
            next[name] = labels[name] ?? AudioService.displayName(device(name));
        labels = next;
        if (!group)
            client.running = true;
        sync.attempts = 0;
        sync.start();
    }

    // PipeWire publishes the sink and its streams asynchronously. Make one change
    // at a time and check the graph again before selecting the group.
    Timer {
        id: sync
        interval: 100
        repeat: true
        property int attempts: 0
        onTriggered: {
            if (++attempts > 30) {
                root.stop("Could not connect the selected outputs.");
                return;
            }
            if (!root.group || writer.running)
                return;
            const id = String(root.group.id);
            const key = "combine.on-demand-stream.";
            const remove = root.routes.find(name => !root.members.includes(name));
            const add = root.members.find(name => !root.routes.includes(name));
            if (remove)
                writer.exec(["pw-metadata", "-d", id, key + remove]);
            else if (add)
                writer.exec(["pw-metadata", id, key + add, JSON.stringify({"target.object": add}), "Spa:String:JSON"]);
            else {
                stop();
                if (!root.active)
                    AudioService.setSink(root.group);
            }
        }
    }

    Process { id: writer }

    // Also release the group when a single output is selected from the stock tile.
    onCurrentChanged: {
        if (current && current !== sinkName && client.running && !busy)
            stop();
    }

    function stop(error = "") {
        sync.stop();
        labels = {};
        errorText = error;
        client.running = false;
    }

    Process {
        id: client
        // Only explicitly targeted streams. Wait for disconnected devices instead of falling back.
        command: ["pw-cli", "-m", "load-module", "libpipewire-module-combine-stream", JSON.stringify({
            "combine.mode": "sink",
            "node.name": root.sinkName,
            "node.description": "Shared Audio",
            "combine.latency-compensate": true,
            "combine.on-demand-streams": true,
            "combine.props": { "audio.position": ["FL", "FR"], "priority.session": 1 },
            "stream.rules": [],
            "stream.props": {
                "node.passive": true, "node.linger": true, "node.dont-move": true,
                "node.dont-fallback": true, "node.dont-reconnect": false
            }
        })]
        onExited: if (root.members.length) root.stop("PipeWire stopped sharing audio.")
    }
}
