import QtQml.Models

import QGroundControl
import QGroundControl.Controls
import QGroundControl.Viewer3D

ToolStripActionList {
    id: _root

    signal displayVehicleProfiles
    signal displayPreFlightChecklist

    model: [
        ToolStripAction {
            text: qsTr("Profiles")
            iconSource: "qrc:/qmlimages/HamburgerThin.svg"
            onTriggered: _root.displayVehicleProfiles()
        },
        Viewer3DShowAction { },
        PreFlightCheckListShowAction { onTriggered: displayPreFlightChecklist() },
        GuidedActionTakeoff { },
        GuidedActionLand { },
        GuidedActionRTL { },
        GuidedActionPause { },
        FlyViewAdditionalActionsButton { },
        FlyViewGripperButton { }
    ]
}
