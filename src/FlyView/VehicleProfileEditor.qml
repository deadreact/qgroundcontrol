import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

QGCPopupDialog {
    id: editor
    property var profile: null
    signal saved(string name)
    title: profile ? qsTr("Edit vehicle profile") : qsTr("New vehicle profile")
    buttons: Dialog.Save | Dialog.Cancel
    acceptButtonEnabled: validationError.length === 0
    property var streams: profile ? profile.streams.slice() : []

    readonly property string validationError: {
        const name = nameField.text.trim()
        if (!name) {
            return qsTr("Enter a profile name.")
        }
        if ((!profile || profile.name !== name) && VehicleProfiles.profiles.some(p => p.name === name)) {
            return qsTr("This profile name is already in use.")
        }
        if (!hostField.text.trim() || /[\s/]/.test(hostField.text.trim())) {
            return qsTr("Enter a hostname or IP address.")
        }
        if (!portField.acceptableInput || !sysIdField.acceptableInput || (udp && !localField.acceptableInput)) {
            return qsTr("Check the port numbers and MAVLink system ID.")
        }
        const urls = streams.filter(s => s)
        if (urls.some(s => !/^(rtsps?|https?|udp):\/\/[^\s/]+(?:\/[^\s]*)?$/i.test(s))) {
            return qsTr("Enter a complete RTSP, HTTP or UDP stream URL.")
        }
        if (urls.some((url, index) => urls.indexOf(url) !== index)) {
            return qsTr("Each camera needs a distinct URL.")
        }
        for (let i = 0; i < actions.count; ++i) {
            const action = actions.get(i)
            if (action.kind === "gpsReset" && (!Number.isInteger(action.relay) || action.relay < 1 || action.relay > 6)) {
                return qsTr("Choose the logical relay assigned to GPS reset.")
            }
            if (!action.label.trim()) {
                return qsTr("Enter a label for each button.")
            }
        }
        return ""
    }
    readonly property bool udp: transportBox.currentText === "UDP"

    ListModel { id: actions }
    Component.onCompleted: {
        if (profile) {
            for (const action of profile.actions) {
                actions.append({kind: action.kind || "telemetry", label: action.label,
                                messageId: action.messageId || 0, relay: action.relay || 0})
            }
        }
    }
    onAccepted: {
        const bindings = []
        for (let i = 0; i < actions.count; ++i) {
            const action = actions.get(i)
            const binding = {kind: action.kind, label: action.label.trim()}
            if (action.kind === "gpsReset") {
                binding.relay = action.relay
            } else {
                binding.messageId = action.messageId
            }
            bindings.push(binding)
        }
        const name = nameField.text.trim()
        VehicleProfiles.saveProfile({
            name: name, transport: transportBox.currentText, host: hostField.text.trim(),
            port: Number(portField.text), localPort: udp ? Number(localField.text) : 0,
            systemId: Number(sysIdField.text), streams: streams.filter(s => s), actions: bindings
        }, profile ? profile.name : "")
        saved(name)
    }

    ColumnLayout {
        width: Math.min(editor.maxContentAvailableWidth, ScreenTools.defaultFontPixelWidth * 62)
        GridLayout {
            Layout.fillWidth: true
            columns: 2
            QGCLabel { text: qsTr("Profile name") }
            QGCTextField {
                id: nameField
                Layout.fillWidth: true
                text: editor.profile ? editor.profile.name : ""
            }
            QGCLabel { text: qsTr("Transport") }
            QGCComboBox {
                id: transportBox
                model: ["UDP", "TCP"]
                currentIndex: editor.profile && editor.profile.transport === "TCP" ? 1 : 0
            }
            QGCLabel { text: qsTr("Remote host") }
            QGCTextField {
                id: hostField
                Layout.fillWidth: true
                text: editor.profile ? editor.profile.host : ""
                placeholderText: qsTr("Hostname or IP address")
            }
            QGCLabel { text: qsTr("Remote port") }
            QGCTextField {
                id: portField
                text: editor.profile ? String(editor.profile.port) : (editor.udp ? "14550" : "5760")
                validator: IntValidator { bottom: 1; top: 65535 }
            }
            QGCLabel { text: qsTr("Local UDP port"); visible: editor.udp }
            QGCTextField {
                id: localField
                visible: editor.udp
                text: editor.profile ? String(editor.profile.localPort) : "0"
                placeholderText: qsTr("0 = automatic")
                validator: IntValidator { bottom: 0; top: 65535 }
            }
            QGCLabel { text: qsTr("MAVLink system ID") }
            QGCTextField {
                id: sysIdField
                text: editor.profile ? String(editor.profile.systemId) : "1"
                validator: IntValidator { bottom: 1; top: 255 }
            }
        }
        QGCLabel { text: qsTr("Camera streams"); font.bold: true }
        Repeater {
            model: 4
            QGCTextField {
                required property int index
                Layout.fillWidth: true
                placeholderText: qsTr("Camera %1 URL (optional)").arg(index + 1)
                text: editor.profile && index < editor.profile.streams.length ? editor.profile.streams[index] : ""
                onTextEdited: {
                    const updated = editor.streams.slice()
                    updated[index] = text.trim()
                    editor.streams = updated
                }
            }
        }
        QGCLabel { text: qsTr("Fly View buttons"); font.bold: true }
        Repeater {
            model: actions
            ColumnLayout {
                id: actionRow
                required property int index
                required property string label
                required property string kind
                required property int messageId
                required property int relay
                Layout.fillWidth: true
                RowLayout {
                    QGCTextField {
                        Layout.fillWidth: true
                        placeholderText: qsTr("Button label")
                        text: actionRow.label
                        onTextEdited: actions.setProperty(actionRow.index, "label", text)
                    }
                    QGCButton {
                        text: "↑"
                        Accessible.name: qsTr("Move earlier")
                        enabled: actionRow.index > 0
                        onClicked: actions.move(actionRow.index, actionRow.index - 1, 1)
                    }
                    QGCButton {
                        text: "↓"
                        Accessible.name: qsTr("Move later")
                        enabled: actionRow.index + 1 < actions.count
                        onClicked: actions.move(actionRow.index, actionRow.index + 1, 1)
                    }
                }
                RowLayout {
                    QGCLabel {
                        visible: actionRow.kind === "gpsReset"
                        text: qsTr("GPS reset")
                    }
                    QGCComboBox {
                        visible: actionRow.kind === "gpsReset"
                        model: ["RELAY1", "RELAY2", "RELAY3", "RELAY4", "RELAY5", "RELAY6"]
                        currentIndex: actionRow.relay - 1
                        onActivated: (i) => actions.setProperty(actionRow.index, "relay", i + 1)
                    }
                    QGCComboBox {
                        visible: actionRow.kind === "telemetry"
                        model: VehicleProfiles.messages.map(m => m.name)
                        currentIndex: VehicleProfiles.messages.findIndex(m => m.id === actionRow.messageId)
                        onActivated: (i) => actions.setProperty(actionRow.index, "messageId", VehicleProfiles.messages[i].id)
                    }
                    QGCButton { text: qsTr("Remove"); onClicked: actions.remove(actionRow.index) }
                }
            }
        }
        QGCButton {
            text: qsTr("Add GPS reset")
            onClicked: actions.append({kind: "gpsReset", label: qsTr("Скидання GPS"), relay: 0, messageId: 0})
        }
        QGCButton {
            text: qsTr("Add telemetry button")
            onClicked: actions.append({kind: "telemetry", label: qsTr("Servo outputs"), messageId: 36, relay: 0})
        }
        QGCLabel {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: editor.validationError
            visible: text.length > 0
        }
    }
}
