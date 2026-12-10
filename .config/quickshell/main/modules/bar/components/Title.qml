pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Hyprland
import qs.components
import qs.config
import qs.services

StyledRect {
    id: root

    readonly property var toplevel: Hyprland.activeToplevel
    readonly property int fullscreenMode: toplevel?.lastIpcObject?.fullscreen ?? 0
    readonly property string windowMode: {
        if ((fullscreenMode & 2) || toplevel?.wayland?.fullscreen)
            return "FULLSCREEN"
        if ((fullscreenMode & 1) || toplevel?.wayland?.maximized)
            return "MAXIMIZED"
        return ""
    }

    extra: 30
    color: ScreenSharing.active ? Colors.screenSharing : (root.windowMode ? Colors.windowMode : Colors.bg2)
    textFormat: Text.PlainText
    visible: text.length > 0

    Connections {
        target: Hyprland

        function onActiveToplevelChanged() {
            Hyprland.refreshToplevels()
        }

        function onRawEvent(event) {
            if (event.name === "fullscreen")
                Hyprland.refreshToplevels()
        }
    }

    text: {
        const prefix = root.windowMode ? root.windowMode + " · " : ""
        if (ScreenSharing.active)
            return prefix + "Screen sharing"
        if (!root.toplevel)
            return ""

        const app = root.toplevel.lastIpcObject?.class || root.toplevel.wayland?.appId || ""
        const title = root.toplevel.title || ""
        const shortenedTitle = title.length > 75 ? title.slice(0, 72) + "..." : title
        return prefix + (app && title ? `${app} [ ${shortenedTitle} ]` : app || shortenedTitle)
    }
}
