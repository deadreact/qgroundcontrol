import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

Rectangle {
    id: bar
    readonly property real padding: ScreenTools.defaultFontPixelWidth / 2
    color: QGroundControl.globalPalette.window
    implicitHeight: row.implicitHeight + 2 * padding

    Flickable {
        id: viewport
        anchors.fill: parent
        anchors.margins: bar.padding
        clip: true
        contentWidth: row.implicitWidth
        contentHeight: row.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.HorizontalFlick
        ScrollBar.horizontal: ScrollBar {}
        Connections {
            target: VehicleProfiles
            function onCurrentChanged() { viewport.contentX = 0 }
        }
        RowLayout {
            id: row
            spacing: bar.padding
            Repeater {
                model: VehicleProfiles.buttons
                QGCButton {
                    required property int index
                    required property var modelData
                    readonly property bool gpsReset: modelData.kind === "gpsReset"
                    text: modelData.label
                    enabled: VehicleProfiles.canRequest && !(gpsReset && VehicleProfiles.waitingForRelay)
                    onClicked: VehicleProfiles.pressButton(index)
                    ToolTip.visible: hovered && gpsReset
                    ToolTip.text: qsTr("Each press toggles the GPS reset relay. Press again to restore it.")
                }
            }
        }
    }
}
