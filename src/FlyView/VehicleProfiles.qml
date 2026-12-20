pragma Singleton

import QtCore
import QtQml
import QGroundControl

QtObject {
    id: root

    readonly property Settings storage: Settings {
        category: "VehicleProfiles"
        property string profilesJson: "[]"
    }
    readonly property var profiles: {
        try {
            const saved = JSON.parse(storage.profilesJson)
            return Array.isArray(saved) ? saved.filter(p => p && typeof p.name === "string"
                                && Array.isArray(p.streams) && Array.isArray(p.actions)) : []
        } catch (error) {
            console.warn("Could not read vehicle profiles:", error)
            return []
        }
    }

    // The old link must finish closing before reusing its UDP port.
    property var pending: null
    property var current: null
    readonly property LinkInterface link: QGroundControl.linkManager.profileLink
    onLinkChanged: {
        if (!link) {
            current = null
            Qt.callLater(openPending)
        }
    }
    property bool closing: false
    property string errorText: ""
    readonly property var vehicleManager: QGroundControl.multiVehicleManager
    readonly property var vehicle: {
        if (!current || !link || closing) {
            return null
        }
        const vehicles = vehicleManager.vehicles
        for (let i = 0; i < vehicles.count; ++i) {
            const v = vehicles.get(i)
            if (v && v.id === current.systemId && v.vehicleLinkManager.primaryLinkObject === link
                    && !v.vehicleLinkManager.communicationLost) {
                return v
            }
        }
        return null
    }
    onVehicleChanged: {
        if (vehicle && vehicleManager.activeVehicle !== vehicle) {
            vehicleManager.activeVehicle = vehicle
        }
    }
    readonly property bool canRequest: !!vehicle && vehicleManager.activeVehicle === vehicle
    readonly property var messages: [
        { name: "SERVO_OUTPUT_RAW", id: 36 },
        { name: "BATTERY_STATUS", id: 147 },
        { name: "SYS_STATUS", id: 1 },
        { name: "AUTOPILOT_VERSION", id: 148 }
    ]
    readonly property var buttons: current ? current.actions : []
    readonly property int setRelayCommand: 181 // MAV_CMD_DO_SET_RELAY
    property bool waitingForRelay: false
    onCanRequestChanged: {
        if (!canRequest) {
            waitingForRelay = false
        }
    }

    readonly property Connections commandResults: Connections {
        target: root.vehicle
        function onMavCommandResult(vehicleId, targetComponent, command, ackResult, failureCode) {
            if (root.vehicle && vehicleId === root.vehicle.id && targetComponent === 1
                    && command === root.setRelayCommand && ackResult !== 5 /* MAV_RESULT_IN_PROGRESS */) {
                root.waitingForRelay = false
            }
        }
    }

    function pressButton(index) {
        const action = buttons[index]
        if (!canRequest || !action) {
            return
        }
        if (action.kind === "gpsReset") {
            if (waitingForRelay || !Number.isInteger(action.relay) || action.relay < 1 || action.relay > 6) {
                return
            }
            // ArduPilot toggles on the vehicle. RELAY1 corresponds to MAVLink relay 0.
            waitingForRelay = true
            vehicle.sendCommand(1, setRelayCommand, true, action.relay - 1, 2)
        } else if (!action.kind || action.kind === "telemetry") {
            requestTelemetry(index)
        }
    }

    function requestTelemetry(index) {
        const action = current && current.actions[index]
        const message = action && messages.find(m => m.id === action.messageId)
        if (canRequest && message) {
            // MAV_COMP_ID_AUTOPILOT1, MAV_CMD_REQUEST_MESSAGE, requested message ID
            vehicle.sendCommand(1, 512, true, message.id)
        }
    }

    function saveProfile(profile, originalName) {
        const updated = profiles.slice()
        const index = updated.findIndex(p => p.name === originalName)
        if (index < 0) {
            updated.push(profile)
        } else {
            updated[index] = profile
        }
        storage.profilesJson = JSON.stringify(updated)
    }

    function removeProfile(name) {
        storage.profilesJson = JSON.stringify(profiles.filter(p => p.name !== name))
    }

    function activate(profile) {
        pending = profile
        errorText = ""
        if (link) {
            current = null
            closing = true
            QGroundControl.linkManager.disconnectLink(link)
        } else {
            openPending()
        }
    }

    function openPending() {
        if (link) {
            return
        }
        const profile = pending
        pending = null
        closing = false
        current = null
        if (!profile) {
            return
        }
        const type = profile.transport === "TCP" ? LinkConfiguration.TypeTcp : LinkConfiguration.TypeUdp
        if (QGroundControl.linkManager.openProfileLink(profile.name, type, profile.host, profile.port, profile.localPort)) {
            current = profile
        } else {
            errorText = qsTr("Could not open the link for %1.").arg(profile.name)
        }
    }

    readonly property Connections linkSignals: Connections {
        target: root.link
        function onConnected() {
            // A switch can be requested while the previous socket is still opening.
            if (root.closing && root.link) {
                QGroundControl.linkManager.disconnectLink(root.link)
            }
        }
        function onCommunicationError(title, error) {
            root.errorText = error
        }
    }
}
