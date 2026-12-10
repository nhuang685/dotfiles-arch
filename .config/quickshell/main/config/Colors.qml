pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import QtQuick

Singleton {
    readonly property color bg: Qt.rgba(238 / 255, 241 / 255, 242 / 255, 0.7)
    readonly property color bg2: "#e0e5e7"
    readonly property color emph: "#2f6277"
    readonly property color urgent: "#ad0000"
    readonly property color windowMode: "#f2c46d"
    readonly property color screenSharing: "#76418c"
    readonly property color transparent: "transparent"
    readonly property color darkText: "#000000"
    readonly property color lightText: "#ffffff"
    readonly property color placeholderText: Qt.darker(bg2, 2)

    function textColor(backgroundColor) {
        const c = Qt.color(backgroundColor)
        return (c.r * 0.299 + c.g * 0.587 + c.b * 0.114) > 186 / 255 ? darkText : lightText
    }
}
