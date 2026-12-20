import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

QGCPopupDialog {
    id: dialog
    title: qsTr("Vehicle profiles")
    buttons: Dialog.Close
    property string selectedName: VehicleProfiles.current ? VehicleProfiles.current.name :
                                  (VehicleProfiles.profiles.length ? VehicleProfiles.profiles[0].name : "")
    readonly property var selected: VehicleProfiles.profiles.find(p => p.name === selectedName)
    readonly property bool inUse: !!selected && ((VehicleProfiles.current && VehicleProfiles.current.name === selectedName)
                                                 || (VehicleProfiles.pending && VehicleProfiles.pending.name === selectedName))

    QGCPopupDialogFactory {
        id: editorFactory
        dialogComponent: Component {
            VehicleProfileEditor { onSaved: (name) => dialog.selectedName = name }
        }
    }
    ColumnLayout {
        width: Math.min(dialog.maxContentAvailableWidth, ScreenTools.defaultFontPixelWidth * 52)
        QGCComboBox {
            Layout.fillWidth: true
            model: VehicleProfiles.profiles.map(p => p.name)
            currentIndex: model.indexOf(dialog.selectedName)
            onActivated: (index) => dialog.selectedName = model[index]
        }
        RowLayout {
            QGCButton { text: qsTr("New"); onClicked: editorFactory.open() }
            QGCButton {
                text: qsTr("Edit")
                enabled: !!dialog.selected && !dialog.inUse
                onClicked: editorFactory.open({profile: dialog.selected})
            }
            QGCButton {
                text: qsTr("Delete")
                enabled: !!dialog.selected && !dialog.inUse
                onClicked: {
                    const name = dialog.selectedName
                    QGroundControl.showMessageDialog(dialog, qsTr("Delete profile"), qsTr("Delete '%1'?").arg(name),
                        Dialog.Ok | Dialog.Cancel, function() {
                            VehicleProfiles.removeProfile(name)
                            dialog.selectedName = VehicleProfiles.profiles.length ? VehicleProfiles.profiles[0].name : ""
                        })
                }
            }
        }
        QGCLabel {
            visible: !!dialog.selected
            text: dialog.selected ? qsTr("%1  %2:%3 · System %4").arg(dialog.selected.transport)
                    .arg(dialog.selected.host).arg(dialog.selected.port).arg(dialog.selected.systemId) : ""
        }
        QGCButton {
            enabled: !!dialog.selected && !VehicleProfiles.closing
            text: dialog.inUse ? qsTr("Disconnect") :
                  (VehicleProfiles.current ? qsTr("Switch and connect") : qsTr("Connect"))
            onClicked: VehicleProfiles.activate(dialog.inUse ? null : dialog.selected)
        }
        QGCLabel {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: VehicleProfiles.errorText || (VehicleProfiles.closing ? qsTr("Closing previous link…") :
                  VehicleProfiles.current ? (VehicleProfiles.vehicle ? qsTr("Connected to %1").arg(VehicleProfiles.current.name) :
                  qsTr("%1: waiting for system %2 on the profile link").arg(VehicleProfiles.current.name)
                  .arg(VehicleProfiles.current.systemId)) : qsTr("Disconnected"))
        }
        Repeater {
            model: VehicleProfiles.current ? VehicleProfiles.current.actions : []
            QGCButton {
                required property var modelData
                required property int index
                visible: !modelData.kind || modelData.kind === "telemetry"
                text: modelData.label
                enabled: VehicleProfiles.canRequest
                onClicked: VehicleProfiles.requestTelemetry(index)
            }
        }
    }
}
