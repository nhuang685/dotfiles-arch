pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Networking as Net
import QtQml.Models
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import qs.components
import qs.config

PopupWindow {
    id: root

    required property string connectionStatus
    readonly property bool hasBackend: Net.Networking.backend !== Net.NetworkBackendType.None
    readonly property bool wifiEnabled: hasBackend && Net.Networking.wifiEnabled && Net.Networking.wifiHardwareEnabled
    readonly property list<Net.WifiDevice> wifiDevices: Array.from(Net.Networking.devices.values)
        .filter(device => device.type === Net.DeviceType.Wifi)
    readonly property list<Net.WifiNetwork> networks: {
        const available = []
        for (const device of root.wifiDevices) {
            for (const network of device.networks.values) {
                if (network.name || network.connected)
                    available.push(network)
            }
        }
        return available
    }
    property Net.WifiNetwork passwordNetwork
    property string message
    property bool editingEnterprise: false

    anchor.edges: Edges.Bottom | Edges.Right
    anchor.gravity: Edges.Bottom | Edges.Left
    anchor.margins.bottom: -6
    anchor.adjustment: PopupAdjustment.Slide
    color: Colors.transparent
    grabFocus: true
    implicitWidth: 440
    implicitHeight: Math.min(editingEnterprise ? 555 : 388, (screen?.height ?? 600) - 40)

    onVisibleChanged: {
        if (!visible) {
            root.passwordNetwork = null
            if (!enterprise.saving)
                root.editingEnterprise = false
        }
    }

    function isEduroam(network: Net.WifiNetwork): bool {
        return network.name.toLowerCase() === "eduroam"
    }

    function isEnterprise(network: Net.WifiNetwork): bool {
        return network.security === Net.WifiSecurityType.WpaEap
            || network.security === Net.WifiSecurityType.Wpa2Eap
            || network.security === Net.WifiSecurityType.Wpa3SuiteB192
    }

    function isPersonal(network: Net.WifiNetwork): bool {
        return network.security === Net.WifiSecurityType.WpaPsk
            || network.security === Net.WifiSecurityType.Wpa2Psk
            || network.security === Net.WifiSecurityType.Sae
    }

    function openProfiles(): void {
        root.visible = false
        Quickshell.execDetached(["sh", "-c",
            "if command -v nm-connection-editor >/dev/null; then exec nm-connection-editor; fi; exec ghostty -e nmtui edit"])
    }

    function openEnterprise(ssid: string, suiteB: bool): void {
        root.passwordNetwork = null
        enterprise.open(ssid, suiteB)
        root.editingEnterprise = true
    }

    function action(network: Net.WifiNetwork): string {
        if (network.connected)
            return "Disconnect"
        if (isEduroam(network) && !isEnterprise(network))
            return "Unavailable"
        if (network.known || isPersonal(network) || network.security === Net.WifiSecurityType.Open
            || network.security === Net.WifiSecurityType.Owe)
            return "Connect"
        return "Set up"
    }

    function activate(network: Net.WifiNetwork): void {
        root.message = ""
        root.passwordNetwork = null
        if (network.connected) {
            network.disconnect()
        } else if (isEduroam(network) && !isEnterprise(network)) {
            return
        } else if (network.known || network.security === Net.WifiSecurityType.Open
            || network.security === Net.WifiSecurityType.Owe) {
            network.connect()
        } else if (isEnterprise(network)) {
            root.openEnterprise(network.name, network.security === Net.WifiSecurityType.Wpa3SuiteB192)
        } else if (isPersonal(network)) {
            root.passwordNetwork = network
            password.forceActiveFocus()
        } else {
            root.openProfiles()
        }
    }

    Instantiator {
        model: root.wifiDevices
        delegate: Binding {
            required property Net.WifiDevice modelData
            target: modelData
            property: "scannerEnabled"
            value: true
            when: root.visible && root.wifiEnabled && !root.editingEnterprise
        }
    }

    StyledRect {
        anchors.fill: parent
        color: Colors.bg2
        focus: true
        Keys.onEscapePressed: root.visible = false

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 8

            RowLayout {
                Layout.fillWidth: true

                StyledText {
                    Layout.fillWidth: true
                    text: root.editingEnterprise ? "Enterprise Wi-Fi" : "Network"
                    color: Colors.textColor(Colors.bg2)
                    font.bold: true
                }

                NetworkButton {
                    text: "Close"
                    onClicked: root.visible = false
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: !root.editingEnterprise
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    StyledText {
                        Layout.fillWidth: true
                        text: root.connectionStatus
                        color: Colors.textColor(Colors.bg2)
                    }
                    NetworkButton {
                        text: root.wifiEnabled ? "Wi-Fi on" : "Wi-Fi off"
                        Accessible.name: root.wifiEnabled ? "Turn Wi-Fi off" : "Turn Wi-Fi on"
                        highlighted: root.wifiEnabled
                        enabled: root.hasBackend && Net.Networking.wifiHardwareEnabled
                        onClicked: Net.Networking.wifiEnabled = !root.wifiEnabled
                    }
                }

                StyledText {
                    visible: !root.wifiEnabled || root.networks.length === 0
                    text: !root.hasBackend ? "NetworkManager is unavailable."
                        : root.wifiEnabled ? "Looking for Wi-Fi networks…" : "Wi-Fi is off or unavailable."
                    color: Colors.textColor(Colors.bg2)
                }

                ListView {
                    id: networkList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 4
                    model: root.wifiEnabled ? root.networks : []
                    Controls.ScrollBar.vertical: Controls.ScrollBar {}

                    delegate: StyledRect {
                        id: row
                        required property Net.WifiNetwork modelData
                        width: networkList.width
                        height: networkRow.implicitHeight + 8
                        color: Colors.bg

                        RowLayout {
                            id: networkRow
                            anchors.fill: parent
                            anchors.margins: 4
                            anchors.leftMargin: 9

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                StyledText {
                                    Layout.fillWidth: true
                                    text: row.modelData.name || "Current Wi-Fi"
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    color: Colors.textColor(Colors.bg)
                                }
                                StyledText {
                                    text: row.modelData.connected ? "Connected"
                                        : root.isEnterprise(row.modelData) ? "Enterprise · " + Math.round(row.modelData.signalStrength * 100) + "%"
                                        : Math.round(row.modelData.signalStrength * 100) + "%"
                                    font.pointSize: Fonts.fontSize - 2
                                    color: Colors.textColor(Colors.bg)
                                }
                            }

                            NetworkButton {
                                text: row.modelData.stateChanging ? "Working…" : root.action(row.modelData)
                                enabled: !row.modelData.stateChanging && text !== "Unavailable"
                                onClicked: root.activate(row.modelData)
                            }
                        }

                        Connections {
                            target: row.modelData
                            function onConnectionFailed() {
                                root.message = "Could not connect to " + (row.modelData.name || "Wi-Fi") + "."
                            }
                        }
                    }
                }

                RowLayout {
                    visible: !!root.passwordNetwork
                    Layout.fillWidth: true

                    Controls.TextField {
                        id: password
                        Layout.fillWidth: true
                        echoMode: TextInput.Password
                        placeholderText: root.passwordNetwork ? "Password for " + root.passwordNetwork.name : "Wi-Fi password"
                        Accessible.name: placeholderText
                        font.family: Fonts.fontFamily
                        font.pointSize: Fonts.fontSize
                        color: Colors.textColor(Colors.bg)
                        placeholderTextColor: Colors.placeholderText
                        background: StyledRect {
                            color: Colors.bg
                            border.color: Colors.emph
                            border.width: password.activeFocus ? 1 : 0
                        }
                        onAccepted: joinButton.clicked()
                        onVisibleChanged: {
                            if (!visible)
                                clear()
                        }
                    }
                    NetworkButton {
                        id: joinButton
                        text: "Join"
                        highlighted: true
                        enabled: password.text.length > 0 && !!root.passwordNetwork
                        onClicked: {
                            if (!enabled)
                                return
                            root.passwordNetwork.connectWithPsk(password.text)
                            root.passwordNetwork = null
                            password.clear()
                        }
                    }
                    NetworkButton {
                        text: "Cancel"
                        onClicked: root.passwordNetwork = null
                    }
                }

                StyledText {
                    Layout.fillWidth: true
                    visible: text.length > 0
                    text: root.message
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    color: Colors.textColor(Colors.bg2)
                }

                RowLayout {
                    NetworkButton {
                        text: "Edit profiles…"
                        enabled: root.hasBackend
                        onClicked: root.openProfiles()
                    }
                    NetworkButton {
                        text: "Set up eduroam…"
                        enabled: root.hasBackend
                        onClicked: root.openEnterprise("eduroam", false)
                    }
                }
            }

            EnterpriseWifi {
                id: enterprise
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: root.editingEnterprise
                onCancelled: root.editingEnterprise = false
                onSaved: ssid => {
                    root.editingEnterprise = false
                    root.message = `Saved profile for ${ssid}.`
                }
                onInstallerRequested: {
                    root.visible = false
                    Qt.openUrlExternally("https://cat.eduroam.org/")
                }
            }
        }
    }
}
