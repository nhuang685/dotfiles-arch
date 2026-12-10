pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Networking as Net
import QtQuick
import qs.components
import qs.config
import qs.services

StyledRect {
    id: root

    readonly property bool screenSharing: ScreenSharing.active

    readonly property Net.Network activeWifi: {
        for (const device of Net.Networking.devices.values) {
            if (device.type !== Net.DeviceType.Wifi)
                continue

            for (const network of device.networks.values) {
                if (network.connected)
                    return network
            }
        }
        return null
    }

    readonly property string wifiLabel: {
        if (root.activeWifi)
            return root.activeWifi.name || "Wi-Fi connected"
        if (Net.Networking.backend === Net.NetworkBackendType.None)
            return "Wi-Fi unavailable"
        if (!Net.Networking.wifiEnabled || !Net.Networking.wifiHardwareEnabled)
            return "Wi-Fi off"
        return "Wi-Fi disconnected"
    }

    readonly property var connectivity: {
        switch (Net.Networking.connectivity) {
        case Net.NetworkConnectivity.Full:
            return { icon: "\u{F05A9}", label: "Online" }
        case Net.NetworkConnectivity.Limited:
            return { icon: "\u{F092B}", label: "Limited" }
        case Net.NetworkConnectivity.Portal:
            return { icon: "\u{F092C}", label: "Sign-in required" }
        case Net.NetworkConnectivity.None:
            return { icon: "\u{F05AA}", label: "Offline" }
        default:
            return { icon: "\u{F092F}", label: "Connectivity unknown" }
        }
    }

    color: Colors.emph
    extra: 15
    textFormat: Text.PlainText
    text: root.screenSharing ? root.connectivity.icon : `${root.wifiLabel} · ${root.connectivity.icon}`

    Accessible.role: root.screenSharing ? Accessible.StaticText : Accessible.Button
    Accessible.name: `${root.screenSharing ? "Wi-Fi" : root.wifiLabel} · ${root.connectivity.label}`
    Accessible.onPressAction: root.togglePanel()

    function togglePanel(): void {
        if (!root.screenSharing)
            panel.visible = !panel.visible
    }

    onScreenSharingChanged: {
        if (root.screenSharing)
            panel.visible = false
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        hoverEnabled: true
        cursorShape: root.screenSharing ? Qt.ArrowCursor : Qt.PointingHandCursor
        onClicked: root.togglePanel()
        onContainsMouseChanged: {
            if (!containsMouse)
                tooltip.visible = false
        }
    }

    Timer {
        interval: 500
        running: mouse.containsMouse && !panel.visible
        onTriggered: tooltip.visible = mouse.containsMouse && !panel.visible
    }

    NetworkPanel {
        id: panel
        anchor.item: root
        connectionStatus: root.connectivity.label
        onVisibleChanged: {
            if (visible)
                tooltip.visible = false
        }
    }

    PopupWindow {
        id: tooltip
        anchor.item: root
        anchor.edges: Edges.Bottom
        anchor.gravity: Edges.Bottom
        // Negative margins extend the anchor past the indicator.
        anchor.margins.bottom: -6
        anchor.adjustment: PopupAdjustment.Slide
        implicitWidth: Math.ceil(tooltipText.implicitWidth)
        implicitHeight: Math.ceil(tooltipText.implicitHeight)
        color: Colors.transparent

        StyledRect {
            anchors.fill: parent
            color: Colors.bg2
            // radius: Config.radius
        }

        StyledText {
            id: tooltipText
            anchors.centerIn: parent
            text: root.connectivity.label
            color: Colors.textColor(Colors.bg2)
            padding: 6
            leftPadding: 10
            rightPadding: 10
        }
    }
}
