using Toybox.Complications;
using Toybox.WatchUi as Ui;

class CASUADelegate extends Ui.WatchFaceDelegate {
    var mView;

    function initialize(view) {
        Ui.WatchFaceDelegate.initialize();
        mView = view;
    }

    // Called by system if onPartialUpdate exceeds the 30ms MIP power budget
    function onPowerBudgetExceeded(powerInfo) {
        if (mView != null) {
            mView.onPowerBudgetExceeded();
        }
    }

    // Connect IQ 4.2+ press-to-open native widgets/complications
    function onPress(clickEvent) {
        if (mView == null || !(Toybox has :Complications)) {
            return false;
        }
        var coords = clickEvent.getCoordinates();
        if (coords == null || coords.size() < 2) {
            return false;
        }
        var compType = mView.getComplicationForTap(coords[0], coords[1]);
        if (compType != null) {
            try {
                Complications.exitTo(new Complications.Id(compType));
                return true;
            } catch (e) {
                return false;
            }
        }
        return false;
    }
}
