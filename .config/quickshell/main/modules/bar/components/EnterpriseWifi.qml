pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import qs.components
import qs.config

ColumnLayout {
    id: root

    readonly property bool saving: saveProcess.running
    readonly property bool tls: method.currentText === "TLS"
    property bool suiteB: false
    property string message
    property var pendingRequest: null
    signal cancelled()
    signal saved(string ssid)
    signal installerRequested()

    function open(networkName: string, requiresSuiteB: bool): void {
        root.suiteB = requiresSuiteB
        root.message = ""
        ssid.text = networkName
        method.currentIndex = requiresSuiteB ? 2 : 0
        inner.currentIndex = 0
        peapVersion.currentIndex = 0
        identity.text = ""
        anonymousIdentity.text = ""
        domain.text = ""
        ca.text = ""
        clientCert.text = ""
        privateKey.text = ""
        password.text = ""
        keyPassword.text = ""
        scroller.contentItem.contentY = 0
    }

    onVisibleChanged: {
        if (!visible) {
            password.text = ""
            keyPassword.text = ""
        }
    }

    component Field: ColumnLayout {
        id: field
        required property string label
        property alias text: input.text
        property alias echoMode: input.echoMode
        property alias placeholderText: input.placeholderText
        spacing: 2

        StyledText {
            text: field.label
            color: Colors.textColor(Colors.bg2)
        }
        Controls.TextField {
            id: input
            Layout.fillWidth: true
            Accessible.name: field.label
            font.family: Fonts.fontFamily
            font.pointSize: Fonts.fontSize
            color: Colors.textColor(Colors.bg)
            placeholderTextColor: Qt.darker(Colors.bg2, 2)
            selectByMouse: true
            background: StyledRect {
                color: Colors.bg
                border.color: Colors.emph
                border.width: input.activeFocus ? 1 : 0
            }
        }
    }

    component Select: Controls.ComboBox {
        id: selector
        font.family: Fonts.fontFamily
        font.pointSize: Fonts.fontSize
        palette.buttonText: Colors.textColor(Colors.bg)
        background: StyledRect {
            color: Colors.bg
            border.color: Colors.emph
            border.width: selector.activeFocus ? 1 : 0
        }
    }

    Controls.ScrollView {
        id: scroller
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        contentWidth: availableWidth
        rightPadding: 8
        Controls.ScrollBar.vertical: Controls.ScrollBar {
            policy: scroller.contentHeight > scroller.availableHeight
                ? Controls.ScrollBar.AlwaysOn : Controls.ScrollBar.AlwaysOff
            contentItem: Rectangle {
                implicitWidth: 5
                radius: width / 2
                color: Colors.emph
            }
        }

        ColumnLayout {
            width: scroller.availableWidth
            spacing: 8
            enabled: !root.saving

            Field {
                id: ssid
                Layout.fillWidth: true
                label: "SSID"
            }

            RowLayout {
                Layout.fillWidth: true
                ColumnLayout {
                    Layout.fillWidth: true
                    StyledText {
                        text: "EAP method"
                        color: Colors.textColor(Colors.bg2)
                    }
                    Select {
                        id: method
                        Layout.fillWidth: true
                        model: ["PEAP", "TTLS", "TLS"]
                        enabled: !root.suiteB
                        Accessible.name: "EAP method"
                        onActivated: inner.currentIndex = 0
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    visible: !root.tls
                    StyledText {
                        text: "Inner authentication"
                        color: Colors.textColor(Colors.bg2)
                    }
                    Select {
                        id: inner
                        Layout.fillWidth: true
                        model: method.currentText === "TTLS"
                            ? ["PAP", "CHAP", "MSCHAP", "MSCHAPv2", "EAP-MSCHAPv2", "EAP-GTC", "EAP-MD5"]
                            : ["MSCHAPv2", "GTC", "MD5"]
                        Accessible.name: "Inner authentication"
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                visible: method.currentText === "PEAP"
                StyledText {
                    text: "PEAP version"
                    color: Colors.textColor(Colors.bg2)
                }
                Select {
                    id: peapVersion
                    Layout.fillWidth: true
                    model: ["Automatic", "0", "1"]
                    Accessible.name: "PEAP version"
                }
            }

            Field {
                id: identity
                Layout.fillWidth: true
                label: "Identity"
                placeholderText: "name@institution.edu"
            }
            Field {
                id: password
                Layout.fillWidth: true
                visible: !root.tls
                label: "Password"
                echoMode: TextInput.Password
            }
            Field {
                id: domain
                Layout.fillWidth: true
                label: "Authentication server domain"
                placeholderText: "radius.institution.edu"
            }
            Field {
                id: ca
                Layout.fillWidth: true
                label: "CA certificate path"
                placeholderText: "/path/to/institution-ca.pem"
            }
            Field {
                id: anonymousIdentity
                Layout.fillWidth: true
                visible: !root.tls
                label: "Anonymous identity (optional)"
            }
            Field {
                id: clientCert
                Layout.fillWidth: true
                visible: root.tls
                label: "Client certificate path (optional with PKCS#12)"
            }
            Field {
                id: privateKey
                Layout.fillWidth: true
                visible: root.tls
                label: "Private key or PKCS#12 path"
            }
            Field {
                id: keyPassword
                Layout.fillWidth: true
                visible: root.tls
                label: "Private key password (optional)"
                echoMode: TextInput.Password
            }
        }
    }

    StyledText {
        Layout.fillWidth: true
        text: root.message
        visible: text.length > 0
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
        color: Colors.textColor(Colors.bg2)
    }

    RowLayout {
        Layout.fillWidth: true

        NetworkButton {
            text: "Back"
            enabled: !root.saving
            onClicked: root.cancelled()
        }
        NetworkButton {
            text: "eduroam installer"
            enabled: !root.saving
            onClicked: root.installerRequested()
        }
        Item { Layout.fillWidth: true }
        NetworkButton {
            text: root.saving ? "Saving…" : "Save profile"
            highlighted: true
            enabled: !root.saving && ssid.text.trim().length > 0 && identity.text.trim().length > 0
                && domain.text.trim().length > 0 && ca.text.trim().length > 0
                && (root.tls ? privateKey.text.trim().length > 0 : password.text.length > 0)
            onClicked: {
                root.message = ""
                root.pendingRequest = {
                    ssid: ssid.text,
                    method: method.currentText.toLowerCase(),
                    inner: inner.currentText.toLowerCase(),
                    peapVersion: peapVersion.currentIndex ? peapVersion.currentText : "",
                    identity: identity.text.trim(),
                    anonymousIdentity: anonymousIdentity.text.trim(),
                    domain: domain.text.trim(),
                    ca: ca.text.trim(),
                    password: root.tls ? "" : password.text,
                    clientCert: clientCert.text.trim(),
                    privateKey: privateKey.text.trim(),
                    keyPassword: root.tls ? keyPassword.text : "",
                    suiteB: root.suiteB
                }
                saveProcess.running = true
            }
        }
    }

    Process {
        id: saveProcess
        command: ["python3", Quickshell.shellDir + "/scripts/save-enterprise-wifi.py"]
        stdinEnabled: true
        stderr: StdioCollector { id: errors }
        onStarted: {
            saveProcess.write(JSON.stringify(root.pendingRequest) + "\n")
            root.pendingRequest = null
        }
        onExited: (code, status) => {
            root.pendingRequest = null
            if (code === 0) {
                password.text = ""
                keyPassword.text = ""
                root.saved(ssid.text)
            } else {
                root.message = errors.text.trim() || "NetworkManager could not save the profile."
            }
        }
    }
}
