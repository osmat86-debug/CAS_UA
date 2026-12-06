using Toybox.Application;
using Toybox.WatchUi as Ui;

class casuaApp extends Application.AppBase {
    var mView = null;

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state) {
    }

    function onStop(state) {
    }

    function getInitialView() {
        mView = new casuaView();
        return [ mView, new CASUADelegate(mView) ];
    }

    function onSettingsChanged() {
        if (mView != null) {
            mView.onSettingsChanged();
        }
        Ui.requestUpdate();
    }
}