import QtQuick
import QtQml.Models

import QGroundControl
import QGroundControl.Controls
import QGroundControl.FlyView

ToolStrip {
    id: _root

    signal displayPreFlightChecklist

    QGCPopupDialogFactory {
        id: profileDialog
        dialogComponent: Component { VehicleProfileDialog {} }
    }

    FlyViewToolStripActionList {
        id: flyViewToolStripActionList

        onDisplayVehicleProfiles: profileDialog.open()
        onDisplayPreFlightChecklist: _root.displayPreFlightChecklist()
    }

    model: flyViewToolStripActionList.model
}
