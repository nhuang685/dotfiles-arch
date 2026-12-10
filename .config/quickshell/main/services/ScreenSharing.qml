pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import QtQuick

Singleton {
    id: root

    readonly property var compositorCasts: JSON.parse(compositor.castsJson)
    readonly property bool active: Object.keys(compositorCasts).length > 0 || hasPortalStream
    readonly property list<PwNode> videoSources: Array.from(Pipewire.nodes.values)
        .filter(node => node?.type === PwNodeType.VideoSource)
    readonly property bool hasPortalStream: {
        for (const node of videoSources) {
            if (node?.name.startsWith("xdph-streaming-") ||
                node?.properties?.["media.name"]?.startsWith("xdph-streaming-"))
                return true
        }
        return false
    }

    PwObjectTracker {
        objects: root.videoSources
    }

    PersistentProperties {
        id: compositor
        reloadableId: "screenSharing"
        property string castsJson: "{}"
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            // Hyprland sends both screencast and screencastv2 for the same session.
            if (event.name !== "screencast")
                return
            const match = /^([01]),([a-z0-9]+)$/.exec(event.data)
            if (!match)
                return

            const owner = match[2]
            const casts = Object.assign({}, root.compositorCasts)
            const count = (casts[owner] ?? 0) + (match[1] === "1" ? 1 : -1)
            if (count > 0)
                casts[owner] = count
            else
                delete casts[owner]
            compositor.castsJson = JSON.stringify(casts)
        }
    }
}
