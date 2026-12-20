import QtQuick
import QtQuick.Layouts
import QtMultimedia

import QGroundControl.Controls

GridLayout {
    id: root
    required property var streams
    columns: streams.length > 1 ? 2 : 1
    rowSpacing: 2
    columnSpacing: 2
    uniformCellWidths: true
    uniformCellHeights: true

    Repeater {
        model: root.streams.slice(0, 4)
        Rectangle {
            id: tile
            required property string modelData
            required property int index
            color: "black"
            Layout.fillWidth: true
            Layout.fillHeight: true
            VideoOutput {
                id: output
                anchors.fill: parent
                fillMode: VideoOutput.PreserveAspectFit
            }
            MediaPlayer {
                id: player
                source: tile.modelData
                videoOutput: output
                Component.onCompleted: play()
                Component.onDestruction: stop()
            }
            QGCLabel {
                anchors.centerIn: parent
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                color: "white"
                text: player.error !== MediaPlayer.NoError
                      ? qsTr("Camera %1: %2").arg(tile.index + 1).arg(player.errorString)
                      : qsTr("Connecting to camera %1…").arg(tile.index + 1)
                visible: player.error !== MediaPlayer.NoError || !player.hasVideo
            }
        }
    }
}
